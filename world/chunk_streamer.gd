class_name ChunkStreamer
extends Node2D
## Keeps the world around the player loaded (design doc: 3x3 active,
## 5x5 generated ahead). Data is generated on a worker thread; views are
## built a few rows per frame. If a chunk the camera can see has no view,
## it is built at once and counted as a stall: stalls are hitches.

signal stalled(chunk: Vector2i)

var stalls := 0
var views_built := 0
var centre_chunk := Vector2i.ZERO

var _gen: ChunkGenerator
var _worker: ChunkWorker
var _tileset: TileSet
var _chunk_size: int
var _tile_size: int
var _active_radius: int
var _generate_radius: int
var _view_unload_radius: int
var _data_unload_radius: int
var _rows_per_frame: int
var _data: Dictionary = {}   # Vector2i -> PackedByteArray
var _views: Dictionary = {}  # Vector2i -> ChunkView (complete, in tree)
var _building: ChunkView = null
var _started := false


func setup(gen: ChunkGenerator, world_cfg: Dictionary, tileset: TileSet) -> void:
	_gen = gen
	_tileset = tileset
	_chunk_size = int(world_cfg["chunk_size_tiles"])
	_tile_size = int(world_cfg["tile_size_px"])
	_active_radius = int(world_cfg["active_radius_chunks"])
	_generate_radius = int(world_cfg["generate_radius_chunks"])
	_view_unload_radius = int(world_cfg["view_unload_radius_chunks"])
	_data_unload_radius = int(world_cfg["data_unload_radius_chunks"])
	_rows_per_frame = int(world_cfg["view_rows_per_frame"])
	_worker = ChunkWorker.new(gen.seed_value, world_cfg)


## Loads the active chunks around a position synchronously (game start).
func load_immediately(pixel: Vector2) -> void:
	centre_chunk = WorldCoords.pixel_to_chunk(pixel, _tile_size, _chunk_size)
	for chunk in WorldCoords.chunks_in_radius(centre_chunk, _active_radius):
		_build_now(chunk)
	_started = true
	_refresh_queue()


## Call once per frame with the player position and the visible world rect.
func update(pixel: Vector2, visible_rect: Rect2) -> void:
	_collect_results()
	var chunk := WorldCoords.pixel_to_chunk(pixel, _tile_size, _chunk_size)
	if chunk != centre_chunk or not _started:
		_started = true
		centre_chunk = chunk
		_unload_far()
		_refresh_queue()
	for needed in visible_chunks(visible_rect):
		if not _views.has(needed):
			stalls += 1
			stalled.emit(needed)
			_build_now(needed)
	_advance_building()


func visible_chunks(rect: Rect2) -> Array[Vector2i]:
	var a := WorldCoords.pixel_to_chunk(rect.position, _tile_size, _chunk_size)
	var b := WorldCoords.pixel_to_chunk(rect.end, _tile_size, _chunk_size)
	var out: Array[Vector2i] = []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			out.append(Vector2i(x, y))
	return out


func has_view(chunk: Vector2i) -> bool:
	return _views.has(chunk)


func has_data(chunk: Vector2i) -> bool:
	return _data.has(chunk)


func view_count() -> int:
	return _views.size()


func data_count() -> int:
	return _data.size()


func loaded_view_chunks() -> Array:
	return _views.keys()


## Tile id at a world tile if its chunk is loaded, else -1.
func loaded_tile_at(tile: Vector2i) -> int:
	var chunk := WorldCoords.tile_to_chunk(tile, _chunk_size)
	if not _data.has(chunk):
		return -1
	var local := tile - WorldCoords.chunk_origin_tile(chunk, _chunk_size)
	return _data[chunk][local.y * _chunk_size + local.x]


func _exit_tree() -> void:
	if _worker:
		_worker.stop()
		_worker = null
	if _building:
		_building.free()
		_building = null


func _collect_results() -> void:
	var results := _worker.take_results()
	for chunk in results:
		if WorldCoords.chunk_distance(chunk, centre_chunk) <= _data_unload_radius:
			_data[chunk] = results[chunk]


func _refresh_queue() -> void:
	var missing: Array[Vector2i] = []
	for chunk in WorldCoords.chunks_in_radius(centre_chunk, _generate_radius):
		if not _data.has(chunk):
			missing.append(chunk)
	_worker.set_queue(missing)


func _unload_far() -> void:
	for chunk in _views.keys():
		if WorldCoords.chunk_distance(chunk, centre_chunk) > _view_unload_radius:
			_views[chunk].queue_free()
			_views.erase(chunk)
	for chunk in _data.keys():
		if WorldCoords.chunk_distance(chunk, centre_chunk) > _data_unload_radius:
			_data.erase(chunk)
	if _building and WorldCoords.chunk_distance(_building.chunk, centre_chunk) > _active_radius:
		_building.free()
		_building = null


func _advance_building() -> void:
	if _building == null:
		for chunk in WorldCoords.chunks_in_radius(centre_chunk, _active_radius):
			if not _views.has(chunk) and _data.has(chunk):
				_building = _new_view(chunk)
				break
	if _building and _building.build_rows(_rows_per_frame):
		_finish_view(_building)
		_building = null


func _build_now(chunk: Vector2i) -> void:
	if _views.has(chunk):
		return
	if not _data.has(chunk):
		_data[chunk] = _gen.generate_chunk(chunk)
	var view: ChunkView
	if _building and _building.chunk == chunk:
		view = _building
		_building = null
	else:
		view = _new_view(chunk)
	view.build_rows(_chunk_size)
	_finish_view(view)


func _new_view(chunk: Vector2i) -> ChunkView:
	var view := ChunkView.new()
	view.setup(chunk, _data[chunk], _tileset, _chunk_size, _tile_size)
	return view


func _finish_view(view: ChunkView) -> void:
	add_child(view)
	_views[view.chunk] = view
	views_built += 1
