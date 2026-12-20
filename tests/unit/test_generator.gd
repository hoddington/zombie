extends GutTest
## Determinism and content of world generation (design doc: same seed,
## same world; tested automatically).

var _cfg: Dictionary


func before_all() -> void:
	_cfg = GameConfig.section("world")


func test_same_seed_same_chunk() -> void:
	var a := ChunkGenerator.new(42, _cfg)
	var b := ChunkGenerator.new(42, _cfg)
	for chunk in [Vector2i(0, 0), Vector2i(-3, 7), Vector2i(1000, -1000)]:
		assert_eq(ChunkGenerator.fingerprint(a.generate_chunk(chunk)),
				ChunkGenerator.fingerprint(b.generate_chunk(chunk)), "chunk %s" % chunk)


func test_generation_order_does_not_matter() -> void:
	var a := ChunkGenerator.new(9, _cfg)
	var b := ChunkGenerator.new(9, _cfg)
	var first := a.generate_chunk(Vector2i(2, 2))
	for c in [Vector2i(5, 5), Vector2i(-1, 0), Vector2i(2, 3)]:
		b.generate_chunk(c)
	assert_eq(ChunkGenerator.fingerprint(b.generate_chunk(Vector2i(2, 2))),
			ChunkGenerator.fingerprint(first))


func test_different_seed_different_world() -> void:
	var a := ChunkGenerator.new(1, _cfg)
	var b := ChunkGenerator.new(2, _cfg)
	var differing := 0
	for x in range(-2, 3):
		if ChunkGenerator.fingerprint(a.generate_chunk(Vector2i(x, 0))) \
				!= ChunkGenerator.fingerprint(b.generate_chunk(Vector2i(x, 0))):
			differing += 1
	assert_gt(differing, 3)


func test_chunk_matches_tile_at() -> void:
	var gen := ChunkGenerator.new(5, _cfg)
	var chunk := Vector2i(-2, 1)
	var data := gen.generate_chunk(chunk)
	var origin := WorldCoords.chunk_origin_tile(chunk, gen.chunk_size)
	for i in [0, 63, 64, 2017, 4095]:
		@warning_ignore("integer_division")
		var t := origin + Vector2i(i % gen.chunk_size, i / gen.chunk_size)
		assert_eq(data[i], gen.tile_at(t.x, t.y), "index %d" % i)


func test_chunk_size_is_64_by_64() -> void:
	var gen := ChunkGenerator.new(5, _cfg)
	assert_eq(gen.generate_chunk(Vector2i.ZERO).size(), 64 * 64)


func test_all_region_and_tile_types_appear() -> void:
	var gen := ChunkGenerator.new(7, _cfg)
	var regions := {}
	var tiles := {}
	for y in range(-1500, 1500, 9):
		for x in range(-1500, 1500, 9):
			regions[gen.regions.region_at(x, y)] = true
			tiles[gen.tile_at(x, y)] = true
	assert_eq(regions.size(), RegionTypes.count(), "regions seen: %s" % [regions.keys()])
	assert_eq(tiles.size(), TileTypes.count(), "tiles seen: %s" % [tiles.keys()])


func test_region_cells_are_coarse_but_edges_are_warped() -> void:
	var gen := ChunkGenerator.new(3, _cfg)
	var cell := gen.regions.cell_tiles
	var unwarped := 0
	for y in range(0, cell * 6, 7):
		var x := cell * 3
		if gen.regions.cell_at(x, y).x != 3:
			unwarped += 1
	assert_gt(unwarped, 0, "cell edges are not straight lines")


func test_arterial_roads_are_continuous() -> void:
	# Each row crosses exactly one north-south arterial per cell column.
	var gen := ChunkGenerator.new(11, _cfg)
	var cell := gen.regions.cell_tiles
	var width := int(_cfg["roads"]["arterial_width_tiles"])
	for ty in range(-300, 300, 13):
		var previous := gen.roads.vertical_arterial_x(0, ty - 1)
		var x := gen.roads.vertical_arterial_x(0, ty)
		assert_true(absi(x - previous) < width, "row %d: road shifts %d tiles" % [ty, x - previous])
		assert_between(x, 0, cell - 1)


func test_roads_bridge_water() -> void:
	var gen := ChunkGenerator.new(11, _cfg)
	# A road tile is never water, so arterials always cross rivers.
	for ty in range(-2000, 2000, 3):
		var x := gen.roads.vertical_arterial_x(0, ty)
		assert_eq(gen.tile_at(x, ty), TileTypes.ROAD)
		if is_failing():
			return


func test_generation_time_per_chunk_within_budget() -> void:
	var gen := ChunkGenerator.new(13, _cfg)
	var started := Time.get_ticks_usec()
	for x in range(8):
		gen.generate_chunk(Vector2i(x, -x))
	var avg_ms := (Time.get_ticks_usec() - started) / 8000.0
	gut.p("average chunk generation: %.1f ms" % avg_ms)
	assert_lt(avg_ms, float(GameConfig.section("debug")["chunk_generation_budget_ms"]))
