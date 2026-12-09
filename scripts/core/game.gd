extends Node3D
## Toot Run: run states, speed and boost, scoring, pickups, river features and collisions.
## Wires the pieces together: River (world), Raft (player), CrocChase, CameraRig, TouchInput, UI, GameAudio,
## WorldLook (light, sky, fog), RunFx (particles), PerfMonitor (FPS + adaptive resolution), DevFlags.

enum State { MENU, PLAY, PAUSED, DEAD }

const START_SPEED := 15.0
const MAX_SPEED := 38.0 # approached slowly: ~31 at 2 min, ~35 at 3, ~37 at 5 (D-026)
const SPEED_CAP := 42.0 # with chili / rocket on top: faster than this you can't react (D-026)
const REVIVE_COST := 200
const PERFECT_GAS := 18.0 # refilled per flip landed clean

var state := State.MENU
var river: River
var raft: Raft
var croc: CrocChase
var cam: CameraRig
var ui: UI
var drops: LensDrops # water on the camera after a landing
var input: TouchInput
var look: WorldLook
var fx: RunFx
var audio: GameAudio
var perf: PerfMonitor
var power: PowerUps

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
var grace_t := 0.0
var checkpoints := 0 # waterfalls passed this run
const CHEST_BASE := 20 # coins in the first checkpoint chest
const CHEST_STEP := 10 # and this many more at each next one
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
var _rapid_t := 0.0

func _ready() -> void:
	randomize()
	ArtStyle.set_from_args()
	look = WorldLook.new()
	add_child(look)
	river = River.new()
	add_child(river)
	raft = Raft.new()
	add_child(raft)
	power = PowerUps.new()
	add_child(power)
	power.setup(raft)
	croc = CrocChase.new()
	add_child(croc)
	cam = CameraRig.new()
	cam.fov = 66
	cam.far = 1200
	add_child(cam)
	cam.current = true
	fx = RunFx.new()
	add_child(fx)
	input = TouchInput.new()
	add_child(input)
	input.swipe.connect(_on_swipe)
	input.tap.connect(_on_tap)
	# no toot boost button any more (D-024): the toot is the beans rocket
	audio = GameAudio.new()
	add_child(audio)
	ui = UI.new()
	add_child(ui)
	drops = LensDrops.new()
	add_child(drops)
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
	perf = PerfMonitor.new()
	ui.add_child(perf)
	if Jungle.available():
		Save.settings.fps = true # phone test build: always show the numbers
	apply_settings()
	_apply_dev_flags()

## Dev flags (docs/TECH.md): seed, density, animal, batch stats, autotest, screenshots.
func _apply_dev_flags() -> void:
	_debug_seed = int(DevFlags.value("--seed=", "0"))
	if DevFlags.has("--obstacles"):
		Save.settings.dev_clear_river = false
	if DevFlags.has("--batch_stats"):
		get_tree().create_timer(1.5).timeout.connect(func():
			DevFlags.print_batch_stats(river, _debug_seed)
			get_tree().quit())
	if DevFlags.value("--density=") != "":
		Save.settings.density = int(DevFlags.value("--density="))
	if DevFlags.value("--animal=") != "":
		raft.set_animal(DevFlags.value("--animal="))
	go_menu()
	if DevFlags.has("--autotest"):
		auto_test = true
		Engine.set_meta("autotest", true)
		autopilot = Autopilot.new()
		start_run()
	elif DevFlags.has("--run"):
		start_run()
	if DevFlags.value("--shots=") != "":
		DevShots.run(self, DevFlags.value("--shots="), DevFlags.args())

# ------------------------------------------------------------------ settings
func apply_settings() -> void:
	var hi: bool = int(Save.settings.quality) >= 1
	look.apply_quality(hi)
	get_viewport().msaa_3d = Viewport.MSAA_2X if hi else Viewport.MSAA_DISABLED
	perf.reset_scale()
	perf.visible = Save.settings.fps
	if not Save.music_on:
		audio.stop_music()
	elif state == State.MENU:
		audio.play_music("music-menu")
	elif state == State.PLAY or state == State.PAUSED:
		audio.play_music("music-rumble-1")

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
	look.apply_biome_mix(0, 0, 1.0)
	cam.snap()

func go_menu() -> void:
	state = State.MENU
	input.enabled = false
	_new_run_world()
	speed = 0.0
	croc.visible = false
	ui.show_menu()
	audio.play_music("music-menu")

func start_run() -> void:
	_new_run_world()
	if DevFlags.value("--start_dist=") != "": # dev: start further down the river
		dist = float(DevFlags.value("--start_dist="))
		river.update(dist)
		_lvl = river.hard_level(dist)
		river.ref = _lvl
	if DevFlags.has("--showcase"):
		river.showcase(dist + 9.0)
	if DevFlags.value("--showcase_at=") != "":
		river.showcase(float(DevFlags.value("--showcase_at=")))
	if DevFlags.has("--food_showcase"):
		river.food_showcase(dist + 9.0)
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
	checkpoints = 0
	_xp_paid_d = 0.0
	_level0 = Save.level
	_mult = Missions.score_mult()
	Missions.run_start()
	power.reset()
	grace_t = 0.0
	croc.start()
	for k in DevFlags.value("--power=").split(",", false): # dev: start with power-ups on (chili,cabbage,soda,magnet,beans)
		if k == "beans":
			_toot_rocket()
		else:
			power.take(k)
	power.step(0.0)
	state = State.PLAY
	input.enabled = true
	input.reset()
	Save.total_runs += 1
	ui.show_hud(Save.total_runs <= 3)
	audio.play_music("music-rumble-1")

func pause() -> void:
	if state != State.PLAY:
		return
	state = State.PAUSED
	audio.pause_music(true)
	ui.show_pause()

func resume() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAY
	audio.pause_music(false)
	input.reset()
	ui.show_hud(false)

func _die(reason: String) -> void:
	if state != State.PLAY:
		return
	if Save.settings.get("dev_revive", false) and not auto_test:
		# dev switch: never die, carry on from here to explore and test
		audio.play("pop", -6.0)
		cam.shake = 0.4
		_clear_ahead()
		var l: int = raft.lane
		raft.reset()
		raft.lane = l
		croc.calm()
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
		audio.play("smash", -2.0)
	else:
		audio.play("pop", -2.0)
		audio.play("fall", -6.0)
	Missions.add_xp(int((dist - _xp_paid_d) * Missions.DIST_XP))
	_xp_paid_d = dist
	var final := int(score + trick_score)
	var new_best := final > Save.best
	if new_best:
		Save.best = final
	Save.best_dist = max(Save.best_dist, int(dist))
	Save.coins += run_coins
	Save.save_data()
	if auto_test:
		_autotest_report(reason)
	var msg := {"croc": "CHOMPED!", "rock": "BONK!", "boulder": "BOULDERED!", "log": "LOGGED!", "pillar": "BONK!",
		"ruinwall": "SMACK!", "wreck": "SHIPWRECKED!", "gate": "WALLED!", "bridge": "CLONK!"}
	await get_tree().create_timer(1.1).timeout
	if state == State.DEAD:
		ui.show_game_over({"title": msg.get(reason, "WIPEOUT!"), "score": final, "best": Save.best, "new_best": new_best,
			"coins": run_coins, "dist": int(dist), "tricks": flips_total, "checkpoints": checkpoints,
			"level_ups": Save.level - _level0,
			"can_revive": revives == 0 and Save.coins >= REVIVE_COST, "revive_cost": REVIVE_COST})

## Tunnels ridden through and bridges / fallen trees gone under (for missions): once each, when the raft is past.
func _count_passes() -> void:
	for o in river.obstacles:
		if o.d > dist:
			break
		if o.has("passed") or o.dead or (o.kind != "gate" and o.kind != "bridge"):
			continue
		if o.d + o.depth < dist:
			o["passed"] = true
			if raft.y < 3.0: # flying over on a rocket doesn't count
				_missions_done(Missions.event("tunnels" if o.kind == "gate" else "dives", 1))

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
	croc.calm()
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
				audio.play("whoosh", -14.0, randf_range(1.1, 1.3))
		"right":
			if raft.move(1):
				audio.play("whoosh", -14.0, randf_range(1.1, 1.3))
		"up":
			raft.jump()
		"down":
			raft.duck()

func _on_tap() -> void:
	if state == State.PLAY:
		raft.jump()

func _on_jumped() -> void:
	audio.play("whoosh", -10.0, randf_range(0.8, 0.95))

## River bends (D-029): the curved world drifts sideways ahead, left and right. Two waves so the bends
## vary in length and strength; straight for the last stretch before a waterfall so the lip is in view.
const BEND_MAX := 0.0045 # sideways drift per m² ahead (was 0.0009): ~33 m at 100 m (fogged by then)
func river_bend(d: float) -> float:
	var b := sin(d / 190.0) * 0.72 + sin(d / 83.0 + 1.3) * 0.28
	var nf := river.next_falls(d)
	b *= smoothstep(25.0, 110.0, nf - d)
	return b

## Beans: the toot rocket. Up over everything for a few seconds, fast, coins along the way; the croc falls back.
const ROCKET_MUL := 1.5
func _toot_rocket() -> void:
	var t := Save.rocket_time()
	raft.rocket(t)
	audio.toot(true)
	audio.play("boost", -4.0)
	speed = max(speed, _target_speed() * 1.3)
	croc.drop_back()
	croc.drop_back()
	cam.kick()
	ui.popup("TOOT ROCKET!", Color(0.6, 1.0, 0.35), true)
	_missions_done(Missions.event("rockets", 1))
	var reach := _target_speed() * ROCKET_MUL * t
	river.sky_coins(dist + 10.0, dist + reach, raft.lane, Raft.ROCKET_H + 0.1)
	_rocket_toot_t = 0.5

var _rocket_toot_t := 0.0
var _xp_paid_d := 0.0 # distance already paid out as XP (a revive dies twice)
var _level0 := 1 # level at the start of the run
var _mult := 1.0 # score multiplier from the player level

## Missions finished just now: a popup each.
func _missions_done(done: Array) -> void:
	for t in done:
		audio.play("pickup", -2.0, 1.4)
		ui.popup("MISSION DONE!  %s" % t, Color(1.0, 0.85, 0.25), true)

## A toot boost: a burst of speed, and the croc falls back.
func _on_tooted(_air: bool) -> void:
	audio.toot(true)
	speed_mod = max(speed_mod, BOOST_MUL)
	speed = max(speed, _target_speed() * 1.5) # a kick right away, not a slow climb
	croc.drop_back()
	cam.kick()
	ui.popup("TOOT BOOST!", Color(0.75, 1.0, 0.45))

func _on_no_gas() -> void:
	audio.play("stall", -10.0, 1.3)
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
			cam.tunnel = river.tunnel_near(dist) and raft.y < 2.5
			cam.follow(raft, speed, false, delta)
		State.DEAD:
			_dead_step(delta)
			cam.follow(raft, 0.0, true, delta)
		State.PAUSED:
			pass
	if state != State.PAUSED:
		river.animate(t)
	look.follow(cam.position)
	if state == State.PLAY or state == State.MENU:
		var bend := river_bend(dist)
		RenderingServer.global_shader_parameter_set("curve_side", bend * BEND_MAX)
		cam.bend = bend
		look.update_biome(river, dist)
	fx.speed_lines.emitting = state == State.PLAY and (speed > 24.0 or (not raft.grounded and raft.vy < -8.0))
	if _slowmo > 0.0:
		_slowmo -= delta / max(Engine.time_scale, 0.01)
		if _slowmo <= 0.0:
			Engine.time_scale = 1.0
	perf.tick(state == State.PLAY and not auto_test)

func _target_speed() -> float:
	return START_SPEED + (MAX_SPEED - START_SPEED) * (1.0 - exp(-run_time / 100.0))

func _play_step(delta: float) -> void:
	if DevFlags.has("--still"):
		river.update(dist)
		river.ref = river.hard_level(dist)
		if DevFlags.has("--dive"):
			raft.duck_t = 0.4
			raft._was_diving = true
		raft.step(delta, false)
		croc.visible = false
		ui.update_hud(int(score), run_coins, int(dist), speed, {"magnet": [0.0, 1.0]})
		return
	run_time += delta
	var surging := raft.boost_t > 0.0 or power.fire() or raft.rocket_t > 0.0
	if raft.rocket_t > 0.0:
		speed_mod = max(speed_mod, ROCKET_MUL)
		_rocket_toot_t -= delta
		if _rocket_toot_t <= 0.0: # little toots all the way
			_rocket_toot_t = randf_range(0.45, 0.8)
			audio.toot(false)
	elif raft.boost_t > 0.0:
		speed_mod = max(speed_mod, BOOST_MUL) # held for the whole boost
	elif power.fire():
		speed_mod = max(speed_mod, PowerUps.CHILI_MUL)
	else:
		speed_mod = move_toward(speed_mod, 1.0, 0.6 * delta)
	speed = move_toward(speed, minf(_target_speed() * speed_mod, SPEED_CAP), (40.0 if surging else 8.0) * delta)
	cam.boost = surging and raft.rocket_t <= 0.0 # the rocket keeps the view: the hero stays big
	dist += speed * delta
	var hold := input.holding
	if auto_test:
		hold = autopilot.drive(self, delta)
		if run_time > 300.0 and DevFlags.has("--quit_on_death"):
			_autotest_report("alive_at_cap")
		if int(run_time / 20.0) != int((run_time - delta) / 20.0):
			print("AUTOTEST t=%.0f dist=%.0f speed=%.1f gas=%.0f danger=%d score=%d coins=%d flips=%d perfect=%d sections=%d" % [run_time, dist, speed,
				raft.gas, croc.danger, int(score + trick_score), run_coins, flips_total, perfects, river.sections_made])
	raft.step(delta, hold and not raft.grounded)
	_falls_step(delta)
	_ramp_step()
	_feature_step(delta)
	river.update(dist)
	# obstacles
	var hit := river.hit_test(raft.x, raft.y, dist, raft.head())
	if raft.rocket_t > 0.0 or raft.rocket_fall or raft.rocket_landed_t > 0.0:
		hit = {} # flying over it all, and a moment to get your bearings after
	if not hit.is_empty() and grace_t <= 0.0 and (power.fire() or power.shielded()):
		_smash(hit)
		hit = {}
	if not hit.is_empty() and grace_t <= 0.0:
		if hit.over or hit.core:
			if auto_test:
				print("HIT kind=%s dd=%.1f lane=%d x=%.1f y=%.2f vy=%.1f grounded=%s gas=%.0f ramp=%s air_toots=%d" % [hit.kind, hit.d - dist, raft.lane, raft.x, raft.y, raft.vy, raft.grounded, raft.gas, not _ramp.is_empty(), raft.air_toots])
			_die(hit.kind)
			return
		# clipped the side while changing lanes: bounce back, croc gets closer (never under a bridge: that's head-on)
		if auto_test:
			print("BUMP kind=%s dd=%.3f lane=%d x=%.1f hitx=%.1f y=%.2f dead=%s n=%d t=%.3f" % [hit.kind, hit.d - dist, raft.lane, raft.x, hit.hx, raft.y, hit.dead, river.obstacles.count(hit), run_time])
		hit.dead = true
		raft.lane = clampi(raft.lane + (1 if raft.x > hit.hx else -1), 0, 2)
		_bump("BUMP!")
		if state != State.PLAY:
			return
	_collect(delta)
	ui.croc_alarm(croc.alarm(), run_time)
	if croc.step(delta, raft, run_time):
		ui.set_croc("")
	if state != State.PLAY:
		return
	power.step(delta)
	grace_t = max(0.0, grace_t - delta)
	score += speed * delta * 0.5 * _mult
	_missions_done(Missions.best("dist", int(dist)))
	_count_passes()
	var pus := power.hud()
	pus["rocket"] = [raft.rocket_t, Save.rocket_time()]
	ui.update_hud(int(score + trick_score), run_coins, int(dist), speed, pus)
	ui.set_gas(raft.gas / raft.gas_max, raft.gas < Raft.BOOST_COST)
	input.boost_rect = ui.toot_btn.get_global_rect().grow(20.0) if ui.toot_btn.is_visible_in_tree() else Rect2()

## Waterfalls: the raft's level steps down at the lip; the render reference eases after it so the camera
## follows the drop instead of jumping.
func _falls_step(delta: float) -> void:
	var lv := river.hard_level(dist)
	if lv < _lvl - 0.01:
		raft.over_lip(_lvl - lv, 1.2) # tip over the lip and drop (was a 6 m/s launch; Keval: "why does it jump")
		_ramp = {}
		checkpoints += 1
		_missions_done(Missions.best("falls", checkpoints))
		audio.play("boost", -4.0)
		ui.popup("CHECKPOINT %d!" % checkpoints, Color(0.55, 0.9, 1.0), true)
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

## Jungle features under the raft: a turtle bounces you up, a whirlpool slows and spins you, rapids bump you.
func _feature_step(delta: float) -> void:
	var f := river.feature_at(raft.x, dist)
	if f.is_empty():
		return
	match f.kind:
		"turtle":
			if raft.grounded and not f.used and abs(f.d - dist) < 1.0:
				f.used = true
				raft.launch(Raft.RAMP_V * 0.95 * Save.jump_mult())
				audio.play("boing", -4.0, 0.85)
				ui.popup("TURTLE BOUNCE!", Color(0.6, 1.0, 0.6))
		"whirl":
			if raft.grounded:
				speed_mod = min(speed_mod, 0.72)
				raft.spin(0.5)
				if not f.used:
					f.used = true
					audio.play("whoosh", -6.0, 0.6)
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
			audio.play("boing", -6.0)
			ui.popup("RAMP!", Color(1.0, 0.85, 0.3))
		else:
			raft.launch(4.0) # slid off the side
		return
	raft.y = 0.0

func _bump(txt: String) -> void:
	audio.play("bump", -2.0)
	cam.shake = 0.4
	raft.stumble()
	combo = 0
	speed_mod = 0.8
	if croc.close_in():
		_die("croc")
		return
	ui.stamp(txt, Color(1.0, 0.55, 0.35))
	ui.set_croc("ONE MORE BUMP AND IT BITES!" if croc.danger >= Save.hits_allowed() else "THE CROC IS RIGHT BEHIND YOU!")

func _dead_step(delta: float) -> void:
	if death_reason == "croc":
		if croc.chomp(delta, raft):
			raft.visible = false
	else:
		raft.tilt.rotation.z = lerp(raft.tilt.rotation.z, 1.3, 1.0 - exp(-6.0 * delta))
		raft.tilt.position.y = lerp(raft.tilt.position.y, 0.1, 1.0 - exp(-4.0 * delta))
	river.update(dist)

func _collect(delta: float) -> void:
	var py := raft.y + 0.7
	var magnet := power.magnet_t > 0.0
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
	if auto_test and p.type != "coin":
		print("PICKUP %s d=%d" % [p.type, int(p.d)])
	match p.type:
		"coin":
			run_coins += 1
			_missions_done(Missions.event("coins", 1))
			audio.play("coin", -12.0, randf_range(0.95, 1.1))
			fx.coin_burst(p.node.global_position)
		"beans":
			_toot_rocket()
			_missions_done(Missions.event("food", 1))
		"magnet":
			audio.play("pickup", -4.0)
			ui.popup(power.take("magnet"), Color(1, 0.35, 0.4))
			_missions_done(Missions.event("food", 1))
		"chili":
			audio.play("boost", -4.0, 1.2)
			ui.popup(power.take("chili"), Color(1.0, 0.5, 0.2), true)
			_missions_done(Missions.event("food", 1))
			croc.drop_back()
			cam.kick()
		"cabbage":
			audio.play("pickup", -4.0, 0.8)
			ui.popup(power.take("cabbage"), Color(0.55, 1.0, 0.45), true)
			_missions_done(Missions.event("food", 1))
		"soda":
			audio.play("pickup", -4.0, 1.3)
			ui.popup(power.take("soda"), Color(0.55, 0.9, 1.0), true)
			_missions_done(Missions.event("food", 1))
		"chest":
			_open_chest(p)

## A head-on hit while on fire (chili) or shielded (cabbage): the obstacle breaks instead.
func _smash(hit: Dictionary) -> void:
	hit.dead = true
	if hit.over:
		# bridges and fallen trees overhead: ride through them, they stay
		if not power.fire():
			power.pop_shield()
			grace_t = 0.6
			ui.popup("SHIELD POP!", Color(0.55, 1.0, 0.45))
		return
	hit.node.visible = false
	audio.play("smash", -4.0)
	cam.shake = 0.35
	fx.coin_burst(Vector3(hit.hx, raft.y_vis + 0.8, 0.0))
	trick_score += 50
	if power.fire():
		ui.popup("SMASH! +50", Color(1.0, 0.55, 0.2))
	else:
		power.pop_shield()
		grace_t = 0.6
		ui.popup("SHIELD POP!", Color(0.55, 1.0, 0.45))

## The checkpoint chest after a waterfall: coins, more at each one. Taking one lane's chest takes the row.
func _open_chest(p: Dictionary) -> void:
	for q in river.pickups:
		if q.type == "chest" and abs(float(q.d) - float(p.d)) < 0.5:
			q.taken = true
			q.node.visible = false
	var n: int = max(checkpoints, 1)
	var reward: int = CHEST_BASE + CHEST_STEP * (n - 1)
	run_coins += reward
	audio.play("pickup", -2.0, 0.9)
	audio.play("coin", -6.0, 0.8)
	fx.coin_burst(p.node.global_position)
	ui.stamp("CHECKPOINT %d" % n, Color(1.0, 0.85, 0.3))
	ui.popup("CHEST +%d COINS" % reward, Color(1.0, 0.85, 0.2), true)

func _on_landed(grade: String, flips: int, air: float) -> void:
	if state != State.PLAY:
		return
	power.on_landed()
	audio.play("splash", -10.0 if air < 0.8 else -5.0)
	if air > 0.9:
		cam.shake = clamp(air * 0.12, 0.1, 0.35)
	if air > 1.0:
		fx.mist_burst(Vector3(raft.x * 0.5, raft.y_vis, 0.5))
	if air > 0.5:
		drops.splash(clampf((air - 0.5) / 1.5, 0.0, 1.0)) # splashed onto the camera
	match grade:
		"crash":
			ui.popup("BELLY FLOP!", Color(1.0, 0.5, 0.35))
			_bump("SPLAT!")
		"perfect":
			combo += 1
			flips_total += flips
			perfects += 1
			var pts := int(200 * flips * combo * _mult)
			_missions_done(Missions.event("flips", flips))
			_missions_done(Missions.best("combo", combo))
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
			ui.popup("+%d" % pts, Color(1.0, 0.85, 0.2), true)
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
	print("AUTOTEST died reason=%s dist=%d t=%.0fs speed=%.1f score=%d coins=%d flips=%d perfect=%d sections=%d checkpoints=%d" % [
		reason, dist, run_time, speed, int(score + trick_score), run_coins, flips_total, perfects, river.sections_made, checkpoints])
	if DevFlags.has("--quit_on_death"):
		get_tree().quit()
