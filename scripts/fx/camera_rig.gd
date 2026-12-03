class_name CameraRig
extends Camera3D
## Chase camera behind and above the raft, looking down the river. Follows lanes partly and rises with big air.

var shake := 0.0
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _ready_once := false
var menu_t := 0.0

func snap() -> void:
	_ready_once = false

func follow(r: Raft, speed: float, dead: bool, delta: float) -> void:
	var back: float = 7.2 + clamp((speed - 15.0) * 0.08, 0.0, 1.4)
	var up: float = 4.4 + max(0.0, r.y) * 0.45
	if dead:
		back += 2.5
		up += 1.5
	var want_pos := Vector3(r.x * 0.55, up, back)
	var want_look := Vector3(r.x * 0.75, 1.1 + r.y * 0.6, -9.0)
	if not _ready_once:
		_pos = want_pos
		_look = want_look
		_ready_once = true
	var k := 1.0 - exp(-7.0 * delta)
	_pos = _pos.lerp(want_pos, k)
	_look = _look.lerp(want_look, 1.0 - exp(-9.0 * delta))
	fov = lerp(fov, 66.0 + clamp((speed - 15.0) * 0.35, 0.0, 7.0), 1.0 - exp(-2.0 * delta))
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
