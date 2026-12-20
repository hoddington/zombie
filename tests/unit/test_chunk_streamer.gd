extends GutTest
## Chunk loading around the player: 3x3 active views, 5x5 data ahead,
## far chunks unloaded, stalls counted when a visible chunk is missing.

var _cfg: Dictionary
var _streamer: ChunkStreamer
var _chunk_px: float


func before_each() -> void:
	_cfg = GameConfig.section("world")
	_chunk_px = float(_cfg["chunk_size_tiles"]) * float(_cfg["tile_size_px"])
	_streamer = ChunkStreamer.new()
	_streamer.setup(ChunkGenerator.new(21, _cfg), _cfg, TilesetBuilder.build(_cfg))
	add_child_autofree(_streamer)


func _centre_of(chunk: Vector2i) -> Vector2:
	return (Vector2(chunk) + Vector2(0.5, 0.5)) * _chunk_px


func _small_rect(pixel: Vector2) -> Rect2:
	return Rect2(pixel - Vector2(10, 10), Vector2(20, 20))


func _pump(pixel: Vector2, frames: int) -> void:
	for i in range(frames):
		_streamer.update(pixel, _small_rect(pixel))
		await get_tree().process_frame


func test_initial_load_builds_3x3() -> void:
	_streamer.load_immediately(_centre_of(Vector2i(0, 0)))
	assert_eq(_streamer.view_count(), 9)
	for chunk in WorldCoords.chunks_in_radius(Vector2i.ZERO, 1):
		assert_true(_streamer.has_view(chunk), "view %s" % chunk)


func test_generates_5x5_ahead_in_background() -> void:
	_streamer.load_immediately(_centre_of(Vector2i.ZERO))
	await _pump(_centre_of(Vector2i.ZERO), 120)
	for chunk in WorldCoords.chunks_in_radius(Vector2i.ZERO, 2):
		assert_true(_streamer.has_data(chunk), "data %s" % chunk)
	assert_eq(_streamer.stalls, 0)


func test_moving_builds_new_views_without_stalls() -> void:
	_streamer.load_immediately(_centre_of(Vector2i.ZERO))
	await _pump(_centre_of(Vector2i.ZERO), 120)
	await _pump(_centre_of(Vector2i(1, 0)), 120)
	for chunk in WorldCoords.chunks_in_radius(Vector2i(1, 0), 1):
		assert_true(_streamer.has_view(chunk), "view %s" % chunk)
	assert_eq(_streamer.stalls, 0)


func test_far_chunks_unload() -> void:
	_streamer.load_immediately(_centre_of(Vector2i.ZERO))
	await _pump(_centre_of(Vector2i(4, 0)), 200)
	assert_false(_streamer.has_view(Vector2i(0, 0)), "view unloaded")
	assert_false(_streamer.has_data(Vector2i(0, 0)), "data unloaded")
	for chunk in _streamer.loaded_view_chunks():
		assert_true(WorldCoords.chunk_distance(chunk, Vector2i(4, 0)) <= int(_cfg["view_unload_radius_chunks"]))


func test_missing_visible_chunk_counts_as_stall_and_is_built() -> void:
	_streamer.load_immediately(_centre_of(Vector2i.ZERO))
	var far := _centre_of(Vector2i(10, 10))
	_streamer.update(far, _small_rect(far))
	assert_eq(_streamer.stalls, 1)
	assert_true(_streamer.has_view(Vector2i(10, 10)))


func test_loaded_tiles_match_generator() -> void:
	_streamer.load_immediately(_centre_of(Vector2i(-1, -1)))
	var gen := ChunkGenerator.new(21, _cfg)
	for tile in [Vector2i(-1, -1), Vector2i(-64, -64), Vector2i(-30, -5)]:
		assert_eq(_streamer.loaded_tile_at(tile), gen.tile_at(tile.x, tile.y), "tile %s" % tile)
