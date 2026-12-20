class_name DebugHud
extends CanvasLayer
## F2 toggles a debug line: FPS, seed, position, region, chunk counts and
## slow frames. "Slow frames 0" after 5 minutes of walking = M0 gate passed.

var slow_frames := 0
var max_frame_ms := 0.0

var _label := Label.new()
var _world: Node
var _slow_ms: float
var _warmup_frames: int
var _frames := 0


func setup(world: Node, debug_cfg: Dictionary) -> void:
	_world = world
	_slow_ms = float(debug_cfg["slow_frame_ms"])
	_warmup_frames = int(debug_cfg["warmup_frames"])
	_label.position = Vector2(4, 2)
	_label.add_theme_font_size_override("font_size", int(debug_cfg["hud_font_size"]))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 3)
	add_child(_label)


func _process(delta: float) -> void:
	_frames += 1
	var ms := delta * 1000.0
	if _frames > _warmup_frames:
		max_frame_ms = maxf(max_frame_ms, ms)
		if ms > _slow_ms:
			slow_frames += 1
	if visible:
		_label.text = _world.debug_text() + "\nFPS %d  slow frames %d  worst %.1f ms" % [
			Engine.get_frames_per_second(), slow_frames, max_frame_ms]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug_hud"):
		visible = not visible
