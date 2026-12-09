class_name CameraRig
extends Camera3D
## Chase camera behind and above the raft, looking down the river. Follows lanes partly and rises with big air.

var shake := 0.0
var _kick := 0.0

## A punch of field of view (perfect landings).
var boost := false # the toot boost: the view widens
var tunnel := false # riding through a rock tunnel: camera low, close and straight behind (no clipping the rock)
var _tunnel_k := 0.0
var _boost_k := 0.0

func kick() -> void:
	_kick = 1.0
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _ready_once := false
var menu_t := 0.0
var _roll := 0.0
var bend := 0.0 # the river's bend ahead, -1..1: the camera looks into it and leans a little

func snap() -> void:
	_ready_once = false

func follow(r: Raft, speed: float, dead: bool, delta: float) -> void:
	var back: float = 6.5 + clamp((speed - 15.0) * 0.08, 0.0, 1.4) # a little closer than 7.2: the hero reads
	# follow the raft's drawn height, but only partly how high it is above the water (so jumps don't
	# yank the camera, and going over a waterfall the camera dives with it)
	var vy: float = r.y + r.y_vis
	var up: float = vy + 4.0 - 0.55 * clamp(r.y, 0.0, 3.0)
	if dead:
		back += 2.5
		up += 1.5
	_tunnel_k = move_toward(_tunnel_k, 1.0 if tunnel else 0.0, delta * 2.2)
	var tk := smoothstep(0.0, 1.0, _tunnel_k)
	back = lerpf(back, 4.6, tk)
	up = lerpf(up, vy + 2.5, tk)
	var want_pos := Vector3(r.x * lerpf(0.55, 1.0, tk), up, back)
	var want_look := Vector3(r.x * lerpf(0.75, 1.0, tk) + bend * 0.9 * (1.0 - tk), 1.1 + vy - 0.4 * clamp(r.y, 0.0, 3.0), -9.0)
	if not _ready_once:
		_pos = want_pos
		_look = want_look
		_ready_once = true
	var k := 1.0 - exp(-7.0 * delta)
	_pos = _pos.lerp(want_pos, k)
	_look = _look.lerp(want_look, 1.0 - exp(-9.0 * delta))
	_kick = max(0.0, _kick - delta * 3.0)
	_boost_k = lerp(_boost_k, 1.0 if boost else 0.0, 1.0 - exp(-(10.0 if boost else 3.0) * delta))
	fov = lerp(fov, 66.0 + clamp((speed - 15.0) * 0.35, 0.0, 7.0) + _kick * 6.0 + _boost_k * 14.0, 1.0 - exp(-6.0 * delta))
	# a little roll into lane changes
	_roll = lerp(_roll, clamp((r.lane_x(r.lane) - r.x) * 0.02, -0.05, 0.05) - bend * 0.035, 1.0 - exp(-6.0 * delta))
	_apply(delta)

func menu_orbit(r: Raft, delta: float, shop: bool) -> void:
	menu_t += delta
	# in front of the animal (it rides towards -z), swaying side to side
	var a := sin(menu_t * 0.35) * 0.55
	var radius := 5.4 if not shop else 4.4
	var c := Vector3(r.x, 1.0, 0)
	var want_pos := c + Vector3(sin(a) * radius, 1.7, -cos(a) * radius)
	var want_look := c + Vector3(0, 0.05, 0)
	if shop:
		# the animal sits in the upper half of the screen, above the shop panel
		want_pos = c + Vector3(sin(a) * radius, 1.3, -cos(a) * radius)
		want_look = c + Vector3(0, -0.9, 0)
	if not _ready_once:
		_pos = want_pos
		_look = want_look
		_ready_once = true
	_pos = _pos.lerp(want_pos, 1.0 - exp(-4.0 * delta))
	_look = _look.lerp(want_look, 1.0 - exp(-4.0 * delta))
	fov = lerp(fov, 55.0, 1.0 - exp(-3.0 * delta))
	_apply(delta)

func _apply(delta: float) -> void:
	shake = max(0.0, shake - delta * 1.6)
	var j := Vector3.ZERO
	if shake > 0.0:
		j = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.35
	position = _pos + j
	look_at(_look + j * 0.5, Vector3.UP)
	rotate_object_local(Vector3(0, 0, 1), _roll)
