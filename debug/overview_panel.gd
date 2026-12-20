class_name OverviewPanel
extends CanvasLayer
## F3 shows a 20x20-chunk overview of the current seed around the player.
## Rendered on a worker thread with its own generator, so the game keeps running.

var _world_cfg: Dictionary
var _debug_cfg: Dictionary
var _seed: int
var _rect := TextureRect.new()
var _status := Label.new()
var _marker := ColorRect.new()
var _thread: Thread = null
var _rendered_centre := Vector2i(2147483647, 0)
var _pending_centre := Vector2i.ZERO
var _player_tile := Vector2i.ZERO


func setup(seed_value: int, world_cfg: Dictionary, debug_cfg: Dictionary) -> void:
	_seed = seed_value
	_world_cfg = world_cfg
	_debug_cfg = debug_cfg
	layer = 10
	visible = false
	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.75)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_marker.size = Vector2(5, 5)
	_marker.color = Color(str(debug_cfg["overview_player_color"]))
	_marker.visible = false
	add_child(_marker)
	# Caption sits at the bottom, clear of the debug line at the top.
	_status.anchor_top = 1.0
	_status.anchor_bottom = 1.0
	_status.offset_left = 4.0
	_status.offset_bottom = -2.0
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_status.add_theme_font_size_override("font_size", int(debug_cfg["hud_font_size"]))
	add_child(_status)


func toggle(player_tile: Vector2i) -> void:
	visible = not visible
	if not visible:
		return
	_player_tile = player_tile
	var centre := WorldCoords.tile_to_chunk(player_tile, int(_world_cfg["chunk_size_tiles"]))
	if centre != _rendered_centre and _thread == null:
		_pending_centre = centre
		_status.text = "Rendering overview of seed %d ..." % _seed
		_thread = Thread.new()
		_thread.start(_render.bind(centre))
	else:
		_status.text = _caption()
		_place_marker()


func _process(_delta: float) -> void:
	if _thread and not _thread.is_alive():
		var image: Image = _thread.wait_to_finish()
		_thread = null
		_rendered_centre = _pending_centre
		_rect.texture = ImageTexture.create_from_image(image)
		_status.text = _caption()
		_place_marker()


func _caption() -> String:
	var n := int(_debug_cfg["overview_size_chunks"])
	return "Seed %d  %dx%d chunks around chunk %s  (F3 closes)" % [_seed, n, n, _rendered_centre]


func _render(centre: Vector2i) -> Image:
	var gen := ChunkGenerator.new(_seed, _world_cfg)
	return OverviewRenderer.render(gen, centre, int(_debug_cfg["overview_size_chunks"]),
			int(_debug_cfg["overview_tiles_per_pixel"]),
			OverviewRenderer.tile_colors(_world_cfg), Color(str(_debug_cfg["overview_grid_color"])))


## Puts the player marker over the (centred) overview image.
func _place_marker() -> void:
	if _rect.texture == null:
		return
	var p := OverviewRenderer.tile_to_pixel(_player_tile, _rendered_centre,
			int(_debug_cfg["overview_size_chunks"]), int(_world_cfg["chunk_size_tiles"]),
			int(_debug_cfg["overview_tiles_per_pixel"]))
	var image_origin := (_rect.size - _rect.texture.get_size()) * 0.5
	_marker.position = (image_origin + Vector2(p) - Vector2(2, 2)).floor()
	_marker.visible = true


func _exit_tree() -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
