class_name LensDrops
extends CanvasLayer
## Water drops on the camera after a big splash (landing a jump): a few clear blobs with a bright rim that slide
## down a little and fade. Drawn as circles: no textures, no shader, cheap.

const LIFE := 1.3
var _drops: Array = [] # {pos, r, t, vy}
var _canvas: Control

func _ready() -> void:
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_drops)
	add_child(_canvas)

## strength 0..1: how many and how big.
func splash(strength: float) -> void:
	var size := _canvas.get_viewport_rect().size
	var n := int(lerpf(4.0, 11.0, clampf(strength, 0.0, 1.0)))
	for i in n:
		var r := randf_range(10.0, 34.0) * size.x / 720.0 * lerpf(0.7, 1.2, strength)
		_drops.append({"pos": Vector2(randf_range(0.05, 0.95) * size.x, randf_range(0.3, 0.95) * size.y),
			"r": r, "t": randf_range(-0.08, 0.0), "vy": randf_range(10.0, 45.0)})

func clear() -> void:
	_drops.clear()
	_canvas.queue_redraw()

func _process(delta: float) -> void:
	if _drops.is_empty():
		return
	for d in _drops:
		d.t += delta
		if d.t > 0.0:
			d.pos.y += d.vy * delta
	_drops = _drops.filter(func(d): return d.t < LIFE)
	_canvas.queue_redraw()

func _draw_drops() -> void:
	for d in _drops:
		if d.t < 0.0:
			continue
		var a: float = (1.0 - smoothstep(LIFE * 0.45, LIFE, d.t)) * smoothstep(0.0, 0.06, d.t)
		var p: Vector2 = d.pos
		var r: float = d.r
		_canvas.draw_circle(p, r, Color(0.75, 0.9, 1.0, 0.16 * a))
		_canvas.draw_circle(p + Vector2(0, r * 0.25), r * 0.75, Color(0.1, 0.25, 0.35, 0.10 * a))
		_canvas.draw_arc(p, r, PI * 0.15, PI * 0.85, 10, Color(1, 1, 1, 0.45 * a), maxf(1.5, r * 0.12))
		_canvas.draw_circle(p + Vector2(-r * 0.35, -r * 0.4), r * 0.18, Color(1, 1, 1, 0.75 * a))
