extends Node3D
## Toot Run (prototype): states, speed, scoring, toot meter, croc chase, pickups, audio. Wires River, Raft, Input, UI.

enum State { MENU, PLAY, PAUSED, DEAD }

const START_SPEED := 15.0
const MAX_SPEED := 32.0
const REVIVE_COST := 200
const DANGER_COOL := 9.0 # seconds without a bump before the croc drops back one step
const PERFECT_GAS := 18.0 # refilled per flip landed clean

var state := State.MENU
var river: River
var raft: Raft
var croc: MeshInstance3D
var cam: CameraRig
var ui: UI
var input: TouchInput
var sun: DirectionalLight3D
var hills: MeshInstance3D
var hills_mat: ShaderMaterial
var sky_mat: ProceduralSkyMaterial
var jsky: ShaderMaterial # the jungle look's painted sky
var env: Environment
var speed_fx: CPUParticles3D
var coin_fx: CPUParticles3D
var mist_fx: CPUParticles3D
var perf: Label

var dist := 0.0
var speed := 0.0
var speed_mod := 1.0
const BOOST_MUL := 1.75 # toot boost: speed x this while it lasts
var run_time := 0.0
var score := 0.0
var trick_score := 0
var run_coins := 0
var flips_total := 0
var perfects := 0
var combo := 0
var revives := 0
var magnet_t := 0.0
var grace_t := 0.0
var danger := 0
var danger_t := 0.0
var croc_z := 30.0
var _ramp: Dictionary = {}
var _seed := 0
var _debug_seed := 0
var auto_test := false
var autopilot: Autopilot
var death_reason := ""
var _lvl := 0.0 # the raft's river level (steps at each waterfall)
var _biome_shown := 0
var _falls_warned := -1.0
var _slowmo := 0.0
# adaptive resolution: drop the 3D resolution when the frame rate dips, raise it back when there's room
var res_scale := 1.0
var _res_frames := 0
var _res_time := 0.0
var _res_good := 0

var sfx := {}
var toots: Array = []
var music: AudioStreamPlayer
var _sfx_pool: Array = []
var _last_toot := -1

func _ready() -> void:
	randomize()
	ArtStyle.set_from_args()
	_setup_environment()
	river = River.new()
	add_child(river)
	raft = Raft.new()
	add_child(raft)
	croc = MeshInstance3D.new()
	croc.mesh = LowPolyStyle.croc() if Jungle.available() else RiverMeshes.croc()
	croc.scale = Vector3.ONE * 0.85
	add_child(croc)
	cam = CameraRig.new()
	cam.fov = 66
	cam.far = 1200
	add_child(cam)
	cam.current = true
	_build_fx()
	input = TouchInput.new()
	add_child(input)
	input.swipe.connect(_on_swipe)
	input.tap.connect(_on_tap)
	input.boost.connect(func(): if state == State.PLAY: raft.boost())
	_setup_audio()
	ui = UI.new()
	add_child(ui)
	ui.play_pressed.connect(start_run)
	ui.retry_pressed.connect(start_run)
	ui.menu_pressed.connect(go_menu)
	ui.revive_pressed.connect(revive)
	ui.pause_pressed.connect(pause)
	ui.resume_pressed.connect(resume)
	ui.look_changed.connect(func(): raft.set_animal(Save.animal); raft.set_raft(Save.raft))
	ui.settings_changed.connect(apply_settings)
	raft.tooted.connect(_on_tooted)
	raft.jumped.connect(_on_jumped)
	raft.landed.connect(_on_landed)
	raft.no_gas.connect(_on_no_gas)
	perf = Label.new()
	perf.position = Vector2(20, 1196)
	perf.add_theme_font_size_override("font_size", 30 if Jungle.available() else 22)
	perf.add_theme_color_override("font_outline_color", Color.BLACK)
	perf.add_theme_constant_override("outline_size", 6)
	ui.add_child(perf)
	if Jungle.available():
		Save.settings.fps = true # phone test build: always show the numbers
	apply_settings()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--seed="):
			_debug_seed = int(a.substr(7))
		if a == "--obstacles":
			Save.settings.dev_clear_river = false
		if a == "--batch_stats":
			get_tree().create_timer(1.5).timeout.connect(func():
				print("BATCH dc=%d %s" % [river.batch.draw_calls(), river.batch.stats()])
				var near_o := []
				for o in river.obstacles:
					near_o.append("%s@%d vis=%s y=%.1f z=%.1f" % [o.kind, int(o.d), o.node.visible, o.node.global_position.y, o.node.global_position.z])
				print("OBST ", " ".join(near_o))
				var fs := []
				for f in river.features:
					fs.append("%s@%d" % [f.kind, int(f.d)])
				print("FEAT ", " ".join(fs))
				var seen := {}
				river.reset(_debug_seed)
				for i in 400:
					river.update(i * 10.0)
					for o in river.obstacles:
						if o.kind in ["bridge", "trunk"] and not seen.has(o.kind):
							seen[o.kind] = o.d
				print("FIRST ", seen)
				get_tree().quit())
		if a.begins_with("--density="):
			Save.settings.density = int(a.substr(10))
		if a.begins_with("--animal="):
			raft.set_animal(a.substr(9))
	go_menu()
	if "--autotest" in args:
		auto_test = true
		Engine.set_meta("autotest", true)
		autopilot = Autopilot.new()
		start_run()
	elif "--run" in args:
		start_run()
	for a in args:
		if a.begins_with("--shots="):
			DevShots.run(self, a.substr(8), args)

# ------------------------------------------------------------------ setup
func _streak_mesh(col: Color, size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Meshes.dot_texture()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	q.material = m
	return q

func _build_fx() -> void:
	# speed lines streaming past the camera
	speed_fx = CPUParticles3D.new()
	speed_fx.amount = 40
	speed_fx.lifetime = 0.35
	speed_fx.emitting = false
	speed_fx.local_coords = false
	speed_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	speed_fx.emission_box_extents = Vector3(7, 3.5, 2)
	speed_fx.direction = Vector3(0, 0, 1)
	speed_fx.spread = 0.0
	speed_fx.gravity = Vector3.ZERO
	speed_fx.initial_velocity_min = 60.0
	speed_fx.initial_velocity_max = 80.0
	var line := BoxMesh.new()
	line.size = Vector3(0.035, 2.6, 0.035)
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	lm.albedo_color = Color(1, 1, 1, 0.28)
	line.material = lm
	speed_fx.mesh = line
	speed_fx.particle_flag_align_y = true # stretch along the way they fly
	speed_fx.position = Vector3(0, 2.5, -14)
	add_child(speed_fx)
	# coin sparkle
	coin_fx = CPUParticles3D.new()
	coin_fx.amount = 10
	coin_fx.lifetime = 0.4
	coin_fx.one_shot = true
	coin_fx.emitting = false
	coin_fx.explosiveness = 1.0
	coin_fx.local_coords = false
	coin_fx.direction = Vector3(0, 1, 0)
	coin_fx.spread = 180.0
	coin_fx.initial_velocity_min = 2.5
	coin_fx.initial_velocity_max = 4.5
	coin_fx.gravity = Vector3(0, -4, 0)
	coin_fx.scale_amount_min = 0.4
	coin_fx.scale_amount_max = 0.9
	coin_fx.mesh = _streak_mesh(Color(1.0, 0.85, 0.3, 0.9), Vector2(0.35, 0.35))
	add_child(coin_fx)
	# spray when landing below a waterfall
	mist_fx = CPUParticles3D.new()
	mist_fx.amount = 70
	mist_fx.lifetime = 1.1
	mist_fx.one_shot = true
	mist_fx.emitting = false
	mist_fx.explosiveness = 0.9
	mist_fx.local_coords = false
	mist_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist_fx.emission_box_extents = Vector3(5.5, 0.3, 1.5)
	mist_fx.direction = Vector3(0, 1, 0.3)
	mist_fx.spread = 35.0
	mist_fx.initial_velocity_min = 4.0
	mist_fx.initial_velocity_max = 9.0
	mist_fx.gravity = Vector3(0, -9, 0)
	mist_fx.damping_min = 1.0
	mist_fx.damping_max = 2.0
	mist_fx.scale_amount_min = 1.0
	mist_fx.scale_amount_max = 2.6
	mist_fx.mesh = _streak_mesh(Color(0.95, 1.0, 1.0, 0.55), Vector2(0.7, 0.7))
	(mist_fx.mesh.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	add_child(mist_fx)

func _setup_environment() -> void:
	RenderingServer.global_shader_parameter_set("fog_color", Color(0.74, 0.86, 0.95))
	RenderingServer.global_shader_parameter_set("fog_start", 70.0)
	RenderingServer.global_shader_parameter_set("fog_end", 150.0)
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sky_mat = sm
	sm.sky_top_color = Color(0.22, 0.52, 0.92)
	sm.sky_horizon_color = Color(0.74, 0.86, 0.95)
	sm.ground_bottom_color = Color(0.35, 0.5, 0.4)
	sm.ground_horizon_color = Color(0.74, 0.86, 0.95)
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.72, 0.9)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.05
	sun.shadow_blur = 2.0
	add_child(sun)
	match ArtStyle.style:
		1: # toy: brighter fill, very soft shadows
			env.ambient_light_energy = 0.8
			sun.shadow_blur = 4.0
			env.tonemap_exposure = 1.05
		2: # cel: flatter fill so the bands read
			env.ambient_light_energy = 0.45
			sun.light_energy = 1.6
		4: # cartoon: warm key light, lavender fill so shadows are coloured, not grey; soft glow; vignette
			env.ambient_light_color = Color(0.62, 0.58, 0.9)
			env.ambient_light_energy = 0.7
			sun.light_energy = 1.3
			sun.shadow_blur = 3.0
			env.tonemap_exposure = 0.95
			env.glow_enabled = false # phone budget: no full-screen glow pass
			var vl := CanvasLayer.new()
			vl.visible = false # phone budget: no full-screen vignette
			vl.layer = -1
			var vr := ColorRect.new()
			vr.set_anchors_preset(Control.PRESET_FULL_RECT)
			vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var vm := ShaderMaterial.new()
			var vs := Shader.new()
			vs.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 d = UV - 0.5;\n\tfloat v = smoothstep(0.35, 0.85, length(d * vec2(1.0, 0.8)));\n\tCOLOR = vec4(0.12, 0.05, 0.25, v * 0.45);\n}\n"
			vm.shader = vs
			vr.material = vm
			vl.add_child(vr)
			add_child(vl)
	if Jungle.available():
		_setup_jungle_look()
	hills = MeshInstance3D.new()
	hills.mesh = RiverMeshes.hills()
	hills_mat = hills.mesh.surface_get_material(0)
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hills.extra_cull_margin = 1000.0
	add_child(hills)
	if jsky:
		hills.visible = false # the jungle closes in; distance is haze, not hills

## The jungle look (Synty pack present): golden side light with cool shade, deep haze, a painted sky, clear water.
func _setup_jungle_look() -> void:
	RenderingServer.global_shader_parameter_set("jungle_look", 1)
	RenderingServer.global_shader_parameter_set("fog_start", 28.0)
	RenderingServer.global_shader_parameter_set("fog_end", 130.0)
	jsky = ShaderMaterial.new()
	jsky.shader = preload("res://shaders/jungle_sky.gdshader")
	env.sky.sky_material = jsky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.64, 0.82)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 2.6
	env.glow_enabled = false # bloom smeared the coins into white blobs and costs a full-screen pass
	env.glow_intensity = 0.4
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true # warm, rich grade
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	sun.light_energy = 1.8
	sun.light_color = Color(1.0, 0.86, 0.64)
	sun.directional_shadow_max_distance = 32.0
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.06

func _setup_audio() -> void:
	for i in 9:
		toots.append(load("res://assets/audio_toot/toot-%d.mp3" % (i + 1)))
	for n in ["pop", "splash", "pickup", "boing", "boost", "smash", "fall", "bump", "stall", "click"]:
		sfx[n] = load("res://assets/audio_toot/%s.mp3" % n)
	sfx["coin"] = load("res://assets/sounds/coin.ogg")
	sfx["whoosh"] = load("res://assets/sounds/whoosh.wav")
	music = AudioStreamPlayer.new()
	music.volume_db = -12.0
	add_child(music)

func _music(track: String) -> void:
	if not Save.music_on:
		music.stop()
		return
	var path := "res://assets/audio_toot/%s.mp3" % track
	if music.stream and music.stream.resource_path == path and music.playing:
		return
	var s: AudioStreamMP3 = load(path)
	s.loop = true
	music.stream = s
	music.play()

func _sfx(n: String, vol := 0.0, pitch := 1.0) -> void:
	if not Save.sound_on or not sfx.has(n):
		return
	_play(sfx[n], vol, pitch)

func _play(stream: AudioStream, vol: float, pitch: float) -> void:
	var p: AudioStreamPlayer = null
	for q in _sfx_pool:
		if not q.playing:
			p = q
			break
	if p == null:
		if _sfx_pool.size() > 12:
			return
		p = AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)
	p.stream = stream
	p.volume_db = vol
	p.pitch_scale = pitch
	p.play()

func _toot_sound(big: bool) -> void:
	if not Save.sound_on:
		return
	var i := randi() % toots.size()
	if i == _last_toot:
		i = (i + 1) % toots.size()
	_last_toot = i
	var pitch: float = Save.animal_def().pitch * randf_range(0.92, 1.08) * (0.9 if big else 1.05)
	_play(toots[i], -4.0 if big else -7.0, pitch)

func apply_settings() -> void:
	var hi: bool = int(Save.settings.quality) >= 1
	sun.shadow_enabled = hi and not jsky # no shadows in the jungle: 40-55 fps with them, 60 without, and it looked better
	get_viewport().msaa_3d = Viewport.MSAA_2X if hi else Viewport.MSAA_DISABLED
	res_scale = 1.0 if hi else 0.8
	get_viewport().scaling_3d_scale = res_scale
	perf.visible = Save.settings.fps
	if not Save.music_on:
		music.stop()
	elif state == State.MENU:
		_music("music-menu")
	elif state == State.PLAY or state == State.PAUSED:
		_music("music-rumble-1")

# ------------------------------------------------------------------ states
func _new_run_world() -> void:
	_seed = _debug_seed if _debug_seed != 0 else randi()
	dist = 0.0
	river.reset(_seed)
	raft.reset()
	_ramp = {}
	_lvl = 0.0
	_biome_shown = 0
	_falls_warned = -1.0
	_apply_biome(0.0, 1.0)
	cam.snap()

func go_menu() -> void:
	state = State.MENU
	input.enabled = false
	_new_run_world()
	speed = 0.0
	croc.visible = false
	ui.show_menu()
	_music("music-menu")

func start_run() -> void:
	_new_run_world()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--start_dist="): # dev: start further down the river
			dist = float(a.substr(13))
			river.update(dist)
			_lvl = river.hard_level(dist)
			river.ref = _lvl
	if "--showcase" in OS.get_cmdline_user_args():
		river.showcase(dist + 9.0)
	for a2 in OS.get_cmdline_user_args():
		if a2.begins_with("--showcase_at="):
			river.showcase(float(a2.substr(14)))
	speed = START_SPEED
	speed_mod = 1.0
	run_time = 0.0
	score = 0.0
	trick_score = 0
	run_coins = 0
	flips_total = 0
	perfects = 0
	combo = 0
	revives = 0
	magnet_t = 0.0
	grace_t = 0.0
	danger = 1 # the croc starts right behind you, then drops back
	danger_t = 0.0
	croc_z = 4.0
	croc.visible = true
	state = State.PLAY
	input.enabled = true
	input.reset()
	Save.total_runs += 1
	ui.show_hud(Save.total_runs <= 3)
	_music("music-rumble-1")

func pause() -> void:
	if state != State.PLAY:
		return
	state = State.PAUSED
	music.stream_paused = true
	ui.show_pause()

func resume() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAY
	music.stream_paused = false
	input.reset()
	ui.show_hud(false)

func _die(reason: String) -> void:
	if state != State.PLAY:
		return
	if Save.settings.get("dev_revive", false) and not auto_test:
		# dev switch: never die, carry on from here to explore and test
		_sfx("pop", -6.0)
		cam.shake = 0.4
		_clear_ahead()
		var l: int = raft.lane
		raft.reset()
		raft.lane = l
		danger = 0
		croc_z = 14.0
		grace_t = 1.5
		return
	Engine.time_scale = 1.0
	_slowmo = 0.0
	state = State.DEAD
	death_reason = reason
	input.enabled = false
	raft.crash()
	cam.shake = 0.7
	if reason == "croc":
		_sfx("smash", -2.0)
	else:
		_sfx("pop", -2.0)
		_sfx("fall", -6.0)
	var final := int(score + trick_score)
	var new_best := final > Save.best
	if new_best:
		Save.best = final
	Save.best_dist = max(Save.best_dist, int(dist))
	Save.coins += run_coins
	Save.save_data()
	if auto_test:
		_autotest_report(reason)
	var msg := {"croc": "CHOMPED!", "rock": "BONK!", "boulder": "BOULDERED!", "log": "LOGGED!"}
	await get_tree().create_timer(1.1).timeout
	if state == State.DEAD:
		ui.show_game_over({"title": msg.get(reason, "WIPEOUT!"), "score": final, "best": Save.best, "new_best": new_best,
			"coins": run_coins, "dist": int(dist), "tricks": flips_total,
			"can_revive": revives == 0 and Save.coins >= REVIVE_COST, "revive_cost": REVIVE_COST})

## Clears the obstacles just around and ahead of the raft (after a revive).
func _clear_ahead(ahead := 45.0) -> void:
	for o in river.obstacles:
		if o.d > dist - 2.0 and o.d < dist + ahead:
			o.dead = true
			o.node.visible = false

func revive() -> void:
	if state != State.DEAD or Save.coins < REVIVE_COST:
		return
	Save.coins -= REVIVE_COST
	Save.save_data()
	revives += 1
	_clear_ahead()
	raft.reset()
	raft.lane = 1
	danger = 0
	croc_z = 14.0
	grace_t = 2.5
	state = State.PLAY
	input.enabled = true
	input.reset()
	cam.snap()
	ui.show_hud(false)

# ------------------------------------------------------------------ input
func _on_swipe(dir: String) -> void:
	if state != State.PLAY:
		return
	match dir:
		"left":
			if raft.move(-1):
				_sfx("whoosh", -14.0, randf_range(1.1, 1.3))
		"right":
			if raft.move(1):
				_sfx("whoosh", -14.0, randf_range(1.1, 1.3))
		"up":
			raft.jump()
		"down":
			raft.duck()

func _on_tap() -> void:
	if state == State.PLAY:
		raft.jump()

func _on_jumped() -> void:
	_sfx("whoosh", -10.0, randf_range(0.8, 0.95))

## A toot boost: a burst of speed, and the croc falls back.
func _on_tooted(_air: bool) -> void:
	_toot_sound(true)
	speed_mod = max(speed_mod, BOOST_MUL)
	speed = max(speed, _target_speed() * 1.5) # a kick right away, not a slow climb
	danger = max(0, danger - 1)
	cam.kick()
	ui.popup("TOOT BOOST!", Color(0.75, 1.0, 0.45))

func _on_no_gas() -> void:
	_sfx("stall", -10.0, 1.3)
	ui.shake_gas()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_P]:
			pause()
		elif state == State.MENU and event.keycode in [KEY_SPACE, KEY_ENTER]:
			start_run()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match state:
			State.PLAY: pause()
			State.PAUSED: resume()
			State.DEAD: go_menu()
			State.MENU:
				if ui.shop.visible or ui.settings_s.visible:
					ui.show_menu()
				else:
					get_tree().quit()

# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	delta = min(delta, 0.05)
	var t := Time.get_ticks_msec() / 1000.0
	match state:
		State.MENU:
			raft.step(delta, false)
			river.update(dist)
			cam.menu_orbit(raft, delta, ui.shop.visible)
		State.PLAY:
			_play_step(delta)
			cam.follow(raft, speed, false, delta)
		State.DEAD:
			_dead_step(delta)
			cam.follow(raft, 0.0, true, delta)
		State.PAUSED:
			pass
	if state != State.PAUSED:
		river.animate(t)
	hills.position = Vector3(cam.position.x, cam.position.y - 6.0, cam.position.z)
	if state == State.PLAY or state == State.MENU:
		RenderingServer.global_shader_parameter_set("curve_side", sin(dist / 260.0) * 0.0009)
		_biome_env()
	speed_fx.emitting = state == State.PLAY and (speed > 24.0 or (not raft.grounded and raft.vy < -8.0))
	if _slowmo > 0.0:
		_slowmo -= delta / max(Engine.time_scale, 0.01)
		if _slowmo <= 0.0:
			Engine.time_scale = 1.0
	_adapt_resolution(delta)
	if perf.visible:
		perf.text = "%d fps  %d dc  %dk tri\nres %d%%  density %dx" % [Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			int(round(res_scale * 100.0)), int(Save.settings.density)] + ("  DEV REVIVE" if Save.settings.get("dev_revive", false) else "")

## Every second: under ~50 fps, 10 % fewer pixels (down to 60 %); four good seconds in a row, 5 % more (up to
## the quality's cap: 100 % on high, 80 % on low).
func _adapt_resolution(_delta: float) -> void:
	if state != State.PLAY or auto_test:
		return
	_res_frames += 1
	_res_time += get_process_delta_time()
	if _res_time < 1.0:
		return
	var fps := _res_frames / _res_time
	_res_frames = 0
	_res_time = 0.0
	var top := 1.0 if int(Save.settings.quality) >= 1 else 0.8
	if fps < 50.0 and res_scale > 0.6:
		res_scale = max(0.6, res_scale - 0.1)
		_res_good = 0
	elif fps > 58.0:
		_res_good += 1
		if _res_good >= 4 and res_scale < top:
			res_scale = min(top, res_scale + 0.05)
			_res_good = 0
	else:
		_res_good = 0
	get_viewport().scaling_3d_scale = res_scale

func _target_speed() -> float:
	return START_SPEED + (MAX_SPEED - START_SPEED) * (1.0 - exp(-run_time / 75.0))

func _play_step(delta: float) -> void:
	if "--still" in OS.get_cmdline_user_args():
		river.update(dist)
		river.ref = river.hard_level(dist)
		if "--dive" in OS.get_cmdline_user_args():
			raft.duck_t = 0.4
			raft._was_diving = true
		raft.step(delta, false)
		croc.visible = false
		ui.update_hud(int(score), run_coins, int(dist), speed, {"magnet": [0.0, 1.0]})
		return
	run_time += delta
	if raft.boost_t > 0.0:
		speed_mod = max(speed_mod, BOOST_MUL) # held for the whole boost
	else:
		speed_mod = move_toward(speed_mod, 1.0, 0.6 * delta)
	speed = move_toward(speed, _target_speed() * speed_mod, (40.0 if raft.boost_t > 0.0 else 8.0) * delta)
	cam.boost = raft.boost_t > 0.0
	dist += speed * delta
	var hold := input.holding
	if auto_test:
		hold = autopilot.drive(self, delta)
		if run_time > 300.0 and "--quit_on_death" in OS.get_cmdline_user_args():
			_autotest_report("alive_at_cap")
		if int(run_time / 20.0) != int((run_time - delta) / 20.0):
			print("AUTOTEST t=%.0f dist=%.0f speed=%.1f gas=%.0f danger=%d score=%d coins=%d flips=%d perfect=%d sections=%d" % [run_time, dist, speed,
				raft.gas, danger, int(score + trick_score), run_coins, flips_total, perfects, river.sections_made])
	raft.step(delta, hold and not raft.grounded)
	_falls_step(delta)
	_ramp_step()
	_feature_step(delta)
	river.update(dist)
	# obstacles
	var hit := river.hit_test(raft.x, raft.y, dist, raft.head())
	if not hit.is_empty() and grace_t <= 0.0:
		if hit.over or abs(hit.x - raft.x) < 0.95:
			if auto_test:
				print("HIT kind=%s dd=%.1f lane=%d x=%.1f y=%.2f vy=%.1f grounded=%s gas=%.0f ramp=%s air_toots=%d" % [hit.kind, hit.d - dist, raft.lane, raft.x, raft.y, raft.vy, raft.grounded, raft.gas, not _ramp.is_empty(), raft.air_toots])
			_die(hit.kind)
			return
		# clipped the side while changing lanes: bounce back, croc gets closer (never under a bridge: that's head-on)
		if auto_test:
			print("BUMP kind=%s dd=%.3f lane=%d x=%.1f hitx=%.1f y=%.2f dead=%s n=%d t=%.3f" % [hit.kind, hit.d - dist, raft.lane, raft.x, hit.x, raft.y, hit.dead, river.obstacles.count(hit), run_time])
		hit.dead = true
		raft.lane = clampi(raft.lane + (1 if raft.x > hit.x else -1), 0, 2)
		_bump("BUMP!")
		if state != State.PLAY:
			return
	_collect(delta)
	_croc_step(delta)
	if state != State.PLAY:
		return
	magnet_t = max(0.0, magnet_t - delta)
	grace_t = max(0.0, grace_t - delta)
	score += speed * delta * 0.5
	ui.update_hud(int(score + trick_score), run_coins, int(dist), speed, {"magnet": [magnet_t, Save.magnet_time()]})
	ui.set_gas(raft.gas / raft.gas_max, raft.gas < Raft.BOOST_COST)
	input.boost_rect = ui.toot_btn.get_global_rect().grow(20.0) if ui.toot_btn.is_visible_in_tree() else Rect2()

## Waterfalls: the raft's level steps down at the lip; the render reference eases after it so the camera
## follows the drop instead of jumping.
func _falls_step(delta: float) -> void:
	var lv := river.hard_level(dist)
	if lv < _lvl - 0.01:
		raft.over_lip(_lvl - lv, 6.0)
		_ramp = {}
		_sfx("boost", -4.0)
		ui.popup("WATERFALL!", Color(0.55, 0.9, 1.0), true)
	_lvl = lv
	river.ref = lerp(river.ref, _lvl, 1.0 - exp(-3.2 * delta))
	raft.y_vis = _lvl - river.ref
	var nf := river.next_falls(dist)
	if nf - dist < 90.0 and _falls_warned != nf:
		_falls_warned = nf
		ui.stamp("WATERFALL AHEAD", Color(0.55, 0.9, 1.0))
	var b := river.biome_at(dist)
	if b != _biome_shown and raft.grounded:
		_biome_shown = b
		ui.stamp(River.BIOMES[b].name, Color(1.0, 0.9, 0.5))

## Sky, fog, sun and hills: blend between biomes around each waterfall.
func _biome_env() -> void:
	var nf := river.next_falls(dist)
	var pf := -1e9
	for f in river.falls:
		if f <= dist:
			pf = f
	var a := river.biome_at(dist)
	var t := 1.0
	var b := a
	if nf - dist < 60.0:
		b = river.biome_at(nf + 5.0)
		t = 1.0 - smoothstep(nf - 60.0, nf + 10.0, dist)
	elif dist - pf < 10.0:
		a = river.biome_at(pf - 5.0)
		b = river.biome_at(dist)
		t = 1.0 - smoothstep(pf - 60.0, pf + 10.0, dist)
	_apply_biome_mix(a, b, t)

func _apply_biome(_d: float, _t: float) -> void:
	_apply_biome_mix(0, 0, 1.0)

func _apply_biome_mix(a: int, b: int, t: float) -> void:
	var A: Dictionary = River.BIOMES[a]
	var B: Dictionary = River.BIOMES[b]
	var fog: Color = B.fog.lerp(A.fog, t)
	RenderingServer.global_shader_parameter_set("fog_color", fog)
	sky_mat.sky_horizon_color = fog
	sky_mat.ground_horizon_color = fog
	sky_mat.sky_top_color = B.sky.lerp(A.sky, t)
	if jsky:
		var top: Color = B.sky.lerp(A.sky, t)
		jsky.set_shader_parameter("top_col", top)
		jsky.set_shader_parameter("mid_col", top.lerp(fog, 0.42))
		jsky.set_shader_parameter("horizon_col", fog)
		jsky.set_shader_parameter("sun_col", B.sun.lerp(A.sun, t))
	sun.light_color = B.sun.lerp(A.sun, t)
	sun.light_energy = lerp(float(B.sun_e), float(A.sun_e), t)
	sun.rotation_degrees = B.sun_rot.lerp(A.sun_rot, t)
	env.ambient_light_color = B.amb.lerp(A.amb, t)
	RenderingServer.global_shader_parameter_set("sun_dir", Basis.from_euler(sun.rotation).z.normalized())
	if ArtStyle.style == 4 and not jsky:
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.62, 0.58, 0.9), 0.6)
	var hc: Color = B.hills.lerp(A.hills, t)
	if jsky:
		hc = fog.lerp(hc, 0.35) # far hills only as a haze silhouette
	hills_mat.set_shader_parameter("hill_col", hc)

## Jungle features under the raft: a turtle bounces you up, a whirlpool slows and spins you, rapids bump you.
var _rapid_t := 0.0
func _feature_step(delta: float) -> void:
	var f := river.feature_at(raft.x, dist)
	if f.is_empty():
		return
	match f.kind:
		"turtle":
			if raft.grounded and not f.used and abs(f.d - dist) < 1.0:
				f.used = true
				raft.launch(Raft.RAMP_V * 0.95 * Save.jump_mult())
				_sfx("boing", -4.0, 0.85)
				ui.popup("TURTLE BOUNCE!", Color(0.6, 1.0, 0.6))
		"whirl":
			if raft.grounded:
				speed_mod = min(speed_mod, 0.72)
				raft.spin(0.5)
				if not f.used:
					f.used = true
					_sfx("whoosh", -6.0, 0.6)
					ui.popup("WHIRLPOOL!", Color(0.6, 0.85, 1.0))
		"rapids":
			_rapid_t -= delta
			if raft.grounded and _rapid_t <= 0.0:
				_rapid_t = 0.22
				raft.launch(3.2)
				cam.kick()
			if not f.used:
				f.used = true
				ui.popup("RAPIDS!", Color(0.85, 0.95, 1.0))

func _ramp_step() -> void:
	if not raft.grounded:
		_ramp = {}
		return
	var r := river.ramp_at(raft.x, dist)
	if not r.is_empty():
		_ramp = r
		raft.y = River.RAMP_H * (dist - r.d) / River.RAMP_LEN
		return
	if not _ramp.is_empty():
		var off_top: bool = dist - _ramp.d >= River.RAMP_LEN
		_ramp = {}
		if off_top:
			raft.launch(Raft.RAMP_V * Save.jump_mult())
			_sfx("boing", -6.0)
			ui.popup("RAMP!", Color(1.0, 0.85, 0.3))
		else:
			raft.launch(4.0) # slid off the side
		return
	raft.y = 0.0

func _bump(txt: String) -> void:
	_sfx("bump", -2.0)
	cam.shake = 0.4
	raft.stumble()
	combo = 0
	speed_mod = 0.8
	danger += 1
	danger_t = 0.0
	if danger > Save.hits_allowed():
		_die("croc")
		return
	ui.stamp(txt, Color(1.0, 0.55, 0.35))
	ui.set_croc("THE CROC IS RIGHT BEHIND YOU!")

func _croc_step(delta: float) -> void:
	danger_t += delta
	if danger > 0 and danger_t > DANGER_COOL:
		danger -= 1
		danger_t = 0.0
		if danger == 0:
			ui.set_croc("")
	# the camera sees the water from z ~2.7 forward, so the croc's jaws only show when it's close
	var want := 14.0 if danger == 0 else (3.4 if danger >= Save.hits_allowed() else 4.3)
	croc_z = move_toward(croc_z, want, 4.0 * delta)
	croc.visible = croc_z < 9.0
	croc.position = Vector3(lerp(croc.position.x, raft.x, 1.0 - exp(-2.5 * delta)), raft.y_vis - 0.12 + sin(run_time * 9.0) * 0.05, croc_z)
	croc.rotation.y = sin(run_time * 4.0) * 0.15
	if danger == 0 and croc_z > 8.0:
		ui.set_croc("")

func _dead_step(delta: float) -> void:
	if death_reason == "croc":
		croc_z = move_toward(croc_z, 1.2, 25.0 * delta)
		croc.position = Vector3(raft.x, 0.2, croc_z)
		if croc_z <= 1.5:
			raft.visible = false
	else:
		raft.tilt.rotation.z = lerp(raft.tilt.rotation.z, 1.3, 1.0 - exp(-6.0 * delta))
		raft.tilt.position.y = lerp(raft.tilt.position.y, 0.1, 1.0 - exp(-4.0 * delta))
	river.update(dist)

func _collect(delta: float) -> void:
	var py := raft.y + 0.7
	var magnet := magnet_t > 0.0
	var rpos := raft.position + Vector3.UP * 0.8
	for p in river.pickups:
		if p.taken:
			continue
		var dd: float = p.d - dist
		if dd > 30.0 or dd < -3.0:
			continue
		if magnet and p.type == "coin" and dd < 16.0:
			var node: Node3D = p.node
			p.x = lerp(float(p.x), raft.x, 1.0 - exp(-10.0 * delta))
			p.y = lerp(float(p.y), py, 1.0 - exp(-10.0 * delta))
			node.position.x = p.x
			node.position.y = p.y
			if abs(dd) < 2.0:
				_take(p)
			continue
		if abs(dd) < 1.2 and abs(p.x - raft.x) < 1.3 and abs(p.y - py) < 1.5:
			_take(p)

func _take(p: Dictionary) -> void:
	p.taken = true
	p.node.visible = false
	match p.type:
		"coin":
			run_coins += 1
			_sfx("coin", -12.0, randf_range(0.95, 1.1))
			coin_fx.global_position = p.node.global_position
			coin_fx.restart()
		"beans":
			raft.gas = min(raft.gas_max, raft.gas + 45.0)
			_sfx("pickup", -4.0)
			ui.popup("TOOT BEANS! +GAS", Color(0.6, 1.0, 0.35))
		"magnet":
			magnet_t = Save.magnet_time()
			_sfx("pickup", -4.0)
			ui.popup("MAGNET!", Color(1, 0.35, 0.4))

func _on_landed(grade: String, flips: int, air: float) -> void:
	if state != State.PLAY:
		return
	_sfx("splash", -10.0 if air < 0.8 else -5.0)
	if air > 0.9:
		cam.shake = clamp(air * 0.12, 0.1, 0.35)
	if air > 1.0:
		mist_fx.global_position = Vector3(raft.x * 0.5, raft.y_vis, 0.5)
		mist_fx.restart()
	match grade:
		"crash":
			ui.popup("BELLY FLOP!", Color(1.0, 0.5, 0.35))
			_bump("SPLAT!")
		"perfect":
			combo += 1
			flips_total += flips
			perfects += 1
			var pts := 200 * flips * combo
			trick_score += pts
			raft.gas = min(raft.gas_max, raft.gas + PERFECT_GAS * flips)
			speed_mod = 1.1
			var name := "BACKFLIP" if flips == 1 else ("DOUBLE FLIP" if flips == 2 else "%dx FLIP" % flips)
			ui.trick(name if combo <= 1 else "%s  x%d" % [name, combo], pts)
			ui.stamp("PERFECT!", Color(0.45, 1.0, 0.55))
			if not auto_test:
				Engine.time_scale = 0.5
				_slowmo = 0.16
			cam.kick()
			ui.popup("+%d  +TOOT" % pts, Color(1.0, 0.85, 0.2), true)
		"sloppy":
			combo = 0
			flips_total += flips
			var pts := 80 * flips
			trick_score += pts
			ui.stamp("SLOPPY", Color(1.0, 0.75, 0.35))
			ui.popup("+%d" % pts, Color(1.0, 0.85, 0.2))
		_:
			if air > 1.2:
				var pts := int(air * 60)
				trick_score += pts
				ui.popup("BIG AIR +%d" % pts, Color(0.7, 1.0, 0.7))

func _autotest_report(reason: String) -> void:
	print("AUTOTEST died reason=%s dist=%d t=%.0fs speed=%.1f score=%d coins=%d flips=%d perfect=%d sections=%d" % [
		reason, dist, run_time, speed, int(score + trick_score), run_coins, flips_total, perfects, river.sections_made])
	if "--quit_on_death" in OS.get_cmdline_user_args():
		get_tree().quit()
