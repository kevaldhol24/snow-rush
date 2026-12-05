class_name TouchInput
extends Node
## One-finger controls for Toot Run.
##   swipe left/right = change lane, swipe down = slam (in the air)
##   tap              = toot jump (on the water) / air toot (in the air)
##   hold             = flip while airborne (keep holding to keep rotating; starts at once)
## Keyboard: arrows / A D = lanes, Space or W = tap (hold it to flip), S / Down = slam.

signal swipe(dir: String) # "left", "right", "up", "down"
signal tap
signal boost # keyboard Shift / B (on touch screens: the TOOT button)

const SWIPE_PX := 55.0
const TAP_MAX_T := 0.22
const TAP_MAX_PX := 40.0
const HOLD_T := 0.0 # flips start the moment the finger is down in the air (a quick tap is rolled back by the assist)

var enabled := true
var holding := false
var _idx := -1
var _start := Vector2.ZERO
var _down_t := 0.0
var _used := false # this touch already became a swipe
var _key_down_t := -1.0
var boost_rect := Rect2() # the TOOT button on screen: a finger there boosts, nothing else

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func reset() -> void:
	_idx = -1
	_used = false
	holding = false
	_key_down_t = -1.0

func _process(_d: float) -> void:
	var t := _now()
	var h := false
	if _idx != -1 and not _used and t - _down_t >= HOLD_T:
		h = true
	if _key_down_t >= 0.0 and t - _key_down_t >= HOLD_T:
		h = true
	holding = h and enabled

func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch and event.pressed and boost_rect.has_point(event.position):
		boost.emit()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _idx == -1:
			_idx = event.index
			_start = event.position
			_down_t = _now()
			_used = false
		elif not event.pressed and event.index == _idx:
			var dt := _now() - _down_t
			if not _used and dt <= TAP_MAX_T and event.position.distance_to(_start) <= TAP_MAX_PX:
				tap.emit()
			_idx = -1
			_used = false
	elif event is InputEventScreenDrag and event.index == _idx and not _used:
		var d: Vector2 = event.position - _start
		if d.length() >= SWIPE_PX:
			_used = true
			if abs(d.x) > abs(d.y):
				swipe.emit("right" if d.x > 0 else "left")
			else:
				swipe.emit("down" if d.y > 0 else "up")
	elif event is InputEventKey and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A:
				if event.pressed: swipe.emit("left")
			KEY_RIGHT, KEY_D:
				if event.pressed: swipe.emit("right")
			KEY_DOWN, KEY_S:
				if event.pressed: swipe.emit("down")
			KEY_SHIFT, KEY_B:
				if event.pressed: boost.emit() # toot boost
			KEY_SPACE, KEY_UP, KEY_W:
				if event.pressed:
					_key_down_t = _now()
					tap.emit()
				else:
					_key_down_t = -1.0
