class_name PerfMonitor
extends Label
## The FPS read-out (Settings → FPS) and adaptive 3D resolution: every second under ~50 fps, 10 % fewer pixels
## (down to 60 %); four good seconds in a row, 5 % more (up to the quality's cap: 100 % on High, 80 % on Low).

const MIN_SCALE := 0.6

var res_scale := 1.0
var _frames := 0
var _time := 0.0
var _good := 0

func _ready() -> void:
	position = Vector2(20, 1196)
	add_theme_font_size_override("font_size", 30 if Jungle.available() else 22)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 6)

static func top_scale() -> float:
	return 1.0 if int(Save.settings.quality) >= 1 else 0.8

## Back to the quality's full resolution (on a settings change).
func reset_scale() -> void:
	res_scale = top_scale()
	get_viewport().scaling_3d_scale = res_scale

## Call every frame. `adapt`: only while a run is being played by a person.
func tick(adapt: bool) -> void:
	if adapt:
		_adapt()
	if visible:
		text = "%d fps  %d dc  %dk tri\nres %d%%  density %dx" % [Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			int(round(res_scale * 100.0)), int(Save.settings.density)] + ("  DEV REVIVE" if Save.settings.get("dev_revive", false) else "")

func _adapt() -> void:
	_frames += 1
	_time += get_process_delta_time()
	if _time < 1.0:
		return
	var fps := _frames / _time
	_frames = 0
	_time = 0.0
	if fps < 50.0 and res_scale > MIN_SCALE:
		res_scale = max(MIN_SCALE, res_scale - 0.1)
		_good = 0
	elif fps > 58.0:
		_good += 1
		if _good >= 4 and res_scale < top_scale():
			res_scale = min(top_scale(), res_scale + 0.05)
			_good = 0
	else:
		_good = 0
	get_viewport().scaling_3d_scale = res_scale
