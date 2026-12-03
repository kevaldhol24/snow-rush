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
var mountains: MeshInstance3D
var env: Environment
var perf: Label

var dist := 0.0
var speed := 0.0
var speed_mod := 1.0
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

var sfx := {}
var toots: Array = []
var music: AudioStreamPlayer
var _sfx_pool: Array = []
var _last_toot := -1

func _ready() -> void:
	randomize()
	_setup_environment()
	river = River.new()
	add_child(river)
	raft = Raft.new()
	add_child(raft)
	croc = MeshInstance3D.new()
	croc.mesh = RiverMeshes.croc()
	croc.scale = Vector3.ONE * 1.15
	add_child(croc)
	cam = CameraRig.new()
	cam.fov = 66
	cam.far = 1200
	add_child(cam)
	cam.current = true
	input = TouchInput.new()
	add_child(input)
	input.swipe.connect(_on_swipe)
	input.tap.connect(_on_tap)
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
	raft.landed.connect(_on_landed)
	raft.no_gas.connect(_on_no_gas)
	perf = Label.new()
	perf.position = Vector2(250, 8)
	perf.add_theme_font_size_override("font_size", 22)
	perf.add_theme_color_override("font_outline_color", Color.BLACK)
	perf.add_theme_constant_override("outline_size", 6)
	ui.add_child(perf)
	apply_settings()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--seed="):
			_debug_seed = int(a.substr(7))
		if a.begins_with("--animal="):
			raft.set_animal(a.substr(9))
	go_menu()
	if "--autotest" in args:
		auto_test = true
		autopilot = Autopilot.new()
		start_run()
	elif "--run" in args:
		start_run()
	for a in args:
		if a.begins_with("--shots="):
			DevShots.run(self, a.substr(8), args)

# ------------------------------------------------------------------ setup
func _setup_environment() -> void:
	RenderingServer.global_shader_parameter_set("fog_color", Color(0.74, 0.86, 0.95))
	RenderingServer.global_shader_parameter_set("fog_start", 70.0)
	RenderingServer.global_shader_parameter_set("fog_end", 150.0)
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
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
	mountains = MeshInstance3D.new()
	mountains.mesh = Meshes.mountains()
	mountains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mountains)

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
	sun.shadow_enabled = hi
	get_viewport().msaa_3d = Viewport.MSAA_2X if hi else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if hi else 0.8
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
	croc_z = 4.4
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

func revive() -> void:
	if state != State.DEAD or Save.coins < REVIVE_COST:
		return
	Save.coins -= REVIVE_COST
	Save.save_data()
	revives += 1
	for o in river.obstacles:
		if o.d > dist - 2.0 and o.d < dist + 45.0:
			o.dead = true
			o.node.visible = false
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
			raft.toot()
		"down":
			raft.slam()

func _on_tap() -> void:
	if state == State.PLAY:
		raft.toot()

func _on_tooted(air: bool) -> void:
	_toot_sound(air)
	if air:
		ui.popup("AIR TOOT!", Color(0.75, 1.0, 0.45))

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
	mountains.position = cam.position + Vector3(0, 138.0, 0)
	if perf.visible:
		perf.text = "%d fps  %d dc  %dk tri" % [Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000]

func _target_speed() -> float:
	return START_SPEED + (MAX_SPEED - START_SPEED) * (1.0 - exp(-run_time / 75.0))

func _play_step(delta: float) -> void:
	run_time += delta
	speed_mod = move_toward(speed_mod, 1.0, 0.25 * delta)
	speed = move_toward(speed, _target_speed() * speed_mod, 8.0 * delta)
	dist += speed * delta
	var hold := input.holding
	if auto_test:
		hold = autopilot.drive(self, delta)
		if run_time > 300.0 and "--quit_on_death" in OS.get_cmdline_user_args():
			_autotest_report("alive_at_cap")
		if int(run_time / 20.0) != int((run_time - delta) / 20.0):
			print("AUTOTEST t=%.0f dist=%.0f speed=%.1f gas=%.0f danger=%d score=%d coins=%d flips=%d perfect=%d rows=%d" % [run_time, dist, speed,
				raft.gas, danger, int(score + trick_score), run_coins, flips_total, perfects, river.rows_made])
	raft.step(delta, hold and not raft.grounded)
	_ramp_step()
	river.update(dist)
	# obstacles
	var hit := river.hit_test(raft.x, raft.y, dist)
	if not hit.is_empty() and grace_t <= 0.0:
		if abs(hit.x - raft.x) < 0.95:
			if auto_test:
				print("HIT kind=%s dd=%.1f lane=%d x=%.1f y=%.2f vy=%.1f grounded=%s gas=%.0f ramp=%s air_toots=%d" % [hit.kind, hit.d - dist, raft.lane, raft.x, raft.y, raft.vy, raft.grounded, raft.gas, not _ramp.is_empty(), raft.air_toots])
			_die(hit.kind)
			return
		# clipped the side while changing lanes: bounce back, croc gets closer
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
	ui.set_gas(raft.gas / raft.gas_max, raft.gas < Raft.JUMP_COST)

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
	var want := 14.0 if danger == 0 else (3.9 if danger >= Save.hits_allowed() else 5.0)
	croc_z = move_toward(croc_z, want, 4.0 * delta)
	croc.visible = croc_z < 9.0
	croc.position = Vector3(lerp(croc.position.x, raft.x, 1.0 - exp(-2.5 * delta)), -0.12 + sin(run_time * 9.0) * 0.05, croc_z)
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
	print("AUTOTEST died reason=%s dist=%d t=%.0fs speed=%.1f score=%d coins=%d flips=%d perfect=%d rows=%d" % [
		reason, dist, run_time, speed, int(score + trick_score), run_coins, flips_total, perfects, river.rows_made])
	if "--quit_on_death" in OS.get_cmdline_user_args():
		get_tree().quit()
