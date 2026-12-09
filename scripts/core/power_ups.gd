class_name PowerUps
extends Node
## Timed power-ups and their effects on the raft:
##   chili   = fire dash: faster, smashes through whatever it hits, the croc falls back
##   cabbage = toot shield: a bubble that takes one hit (or pops after a while)
##   soda    = fizzy double jump: one more jump in the air, every jump
##   magnet  = pulls coins in
## Game asks `fire()` / `shielded()` when the raft hits something and feeds the HUD from `hud()`.

const CHILI_TIME := 4.0
const CHILI_MUL := 1.45 # speed x this while it lasts
const SODA_TIME := 10.0
const SHIELD_TIME := 20.0

var magnet_t := 0.0
var chili_t := 0.0
var soda_t := 0.0
var shield_t := 0.0

var raft: Raft
var _bubble: MeshInstance3D
var _bubble_mat: StandardMaterial3D
var _flames: CPUParticles3D
var _fizz: CPUParticles3D
var _t := 0.0

func setup(r: Raft) -> void:
	raft = r
	_bubble = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.45
	sm.height = 2.4
	sm.radial_segments = 16
	sm.rings = 8
	_bubble_mat = StandardMaterial3D.new()
	_bubble_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bubble_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_bubble_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bubble_mat.albedo_color = Color(0.45, 1.0, 0.4, 0.22)
	sm.material = _bubble_mat
	_bubble.mesh = sm
	_bubble.position = Vector3(0, 0.75, 0)
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble.visible = false
	raft.add_child(_bubble)
	_flames = _particles(Color(1.0, 0.45, 0.1, 0.9), 40, 0.45, Vector3(0, 0.4, 0.9))
	_flames.direction = Vector3(0, 0.6, 1)
	_flames.initial_velocity_min = 3.0
	_flames.initial_velocity_max = 6.0
	_flames.emission_box_extents = Vector3(0.7, 0.2, 0.3)
	_fizz = _particles(Color(0.6, 0.95, 1.0, 0.8), 18, 0.7, Vector3(0, 0.3, 0))
	_fizz.direction = Vector3(0, 1, 0)
	_fizz.initial_velocity_min = 1.0
	_fizz.initial_velocity_max = 2.5
	_fizz.emission_box_extents = Vector3(0.9, 0.2, 0.9)

func _particles(col: Color, amount: int, life: float, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.mesh = RunFx._dot_quad(col, Vector2(0.45, 0.45))
	p.position = pos
	raft.add_child(p)
	return p

func reset() -> void:
	magnet_t = 0.0
	chili_t = 0.0
	soda_t = 0.0
	shield_t = 0.0
	raft.extra_jumps = 0
	_sync()

func fire() -> bool:
	return chili_t > 0.0

func shielded() -> bool:
	return shield_t > 0.0

## The shield took a hit.
func pop_shield() -> void:
	shield_t = 0.0
	_sync()

## Starts a power-up. Returns the popup text.
func take(kind: String) -> String:
	match kind:
		"chili":
			chili_t = CHILI_TIME
			return "CHILI DASH!"
		"cabbage":
			shield_t = SHIELD_TIME
			return "CABBAGE SHIELD!"
		"soda":
			soda_t = SODA_TIME
			raft.extra_jumps = 1
			return "FIZZY DOUBLE JUMP!"
		"magnet":
			magnet_t = Save.magnet_time()
			return "MAGNET!"
	return ""

## Each landing refills the soda's air jump.
func on_landed() -> void:
	if soda_t > 0.0:
		raft.extra_jumps = 1

func step(delta: float) -> void:
	_t += delta
	magnet_t = max(0.0, magnet_t - delta)
	chili_t = max(0.0, chili_t - delta)
	shield_t = max(0.0, shield_t - delta)
	if soda_t > 0.0:
		soda_t = max(0.0, soda_t - delta)
		if soda_t == 0.0:
			raft.extra_jumps = 0
	_sync()
	if _bubble.visible:
		# wobble, and blink in the last two seconds
		var s := 1.0 + sin(_t * 7.0) * 0.03
		_bubble.scale = Vector3(s, 1.0 / s, s)
		var a := 0.22 if shield_t > 2.0 or fmod(_t, 0.3) < 0.18 else 0.06
		_bubble_mat.albedo_color.a = a

func _sync() -> void:
	_bubble.visible = shield_t > 0.0
	_flames.emitting = chili_t > 0.0
	_fizz.emitting = soda_t > 0.0

## HUD bars: name -> [time left, full time].
func hud() -> Dictionary:
	return {"magnet": [magnet_t, Save.magnet_time()], "chili": [chili_t, CHILI_TIME],
		"soda": [soda_t, SODA_TIME], "shield": [shield_t, SHIELD_TIME]}
