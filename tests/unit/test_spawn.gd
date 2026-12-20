extends GutTest
## A new game always starts in a suburb, on a walkable tile.


func test_spawn_is_walkable_suburb_for_many_seeds() -> void:
	var cfg := GameConfig.section("world")
	for seed_value in [1, 2, 3, 42, 1234, 99999, 2147483000]:
		var gen := ChunkGenerator.new(seed_value, cfg)
		var tile := SpawnFinder.find_spawn_tile(gen, cfg["spawn"])
		assert_eq(gen.regions.region_at(tile.x, tile.y), RegionTypes.SUBURB, "seed %d" % seed_value)
		assert_false(TileTypes.is_blocking(gen.tile_at(tile.x, tile.y)), "seed %d" % seed_value)


func test_spawn_is_deterministic() -> void:
	var cfg := GameConfig.section("world")
	var a := SpawnFinder.find_spawn_tile(ChunkGenerator.new(77, cfg), cfg["spawn"])
	var b := SpawnFinder.find_spawn_tile(ChunkGenerator.new(77, cfg), cfg["spawn"])
	assert_eq(a, b)
