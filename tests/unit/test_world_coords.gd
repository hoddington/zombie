extends GutTest


func test_floor_div_handles_negatives() -> void:
	assert_eq(WorldCoords.floor_div(0, 64), 0)
	assert_eq(WorldCoords.floor_div(63, 64), 0)
	assert_eq(WorldCoords.floor_div(64, 64), 1)
	assert_eq(WorldCoords.floor_div(-1, 64), -1)
	assert_eq(WorldCoords.floor_div(-64, 64), -1)
	assert_eq(WorldCoords.floor_div(-65, 64), -2)


func test_tile_to_chunk_and_back() -> void:
	for tile in [Vector2i(0, 0), Vector2i(-1, -1), Vector2i(130, -200), Vector2i(-64, 64)]:
		var chunk := WorldCoords.tile_to_chunk(tile, 64)
		var origin := WorldCoords.chunk_origin_tile(chunk, 64)
		var local: Vector2i = tile - origin
		assert_between(local.x, 0, 63, "local x of %s" % tile)
		assert_between(local.y, 0, 63, "local y of %s" % tile)


func test_ground_to_chunk_negative_positions() -> void:
	assert_eq(WorldCoords.ground_to_chunk(Vector2(-0.01, -0.01), 64), Vector2i(-1, -1))
	assert_eq(WorldCoords.ground_to_chunk(Vector2(63.99, 64.0), 64), Vector2i(0, 1))
	assert_eq(WorldCoords.ground_of(Vector3(1, 2, 3)), Vector2(1, 3))


func test_chunks_in_radius_sizes_and_order() -> void:
	var three := WorldCoords.chunks_in_radius(Vector2i(5, -3), 1)
	var five := WorldCoords.chunks_in_radius(Vector2i(5, -3), 2)
	assert_eq(three.size(), 9, "3x3 active")
	assert_eq(five.size(), 25, "5x5 generated")
	assert_eq(five[0], Vector2i(5, -3), "nearest first")
	for i in range(1, five.size()):
		var d_prev := WorldCoords.chunk_distance(five[i - 1], Vector2i(5, -3))
		var d := WorldCoords.chunk_distance(five[i], Vector2i(5, -3))
		assert_true(d >= d_prev, "rings ascend")
