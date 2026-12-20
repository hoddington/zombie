extends GutTest


func test_config_sections_load() -> void:
	for section_name in ["world", "player", "debug", "smoke"]:
		assert_false(GameConfig.section(section_name).is_empty(), section_name)


func test_design_doc_values() -> void:
	var w := GameConfig.section("world")
	assert_eq(int(w["chunk_size_tiles"]), 64, "chunk size 64x64")
	assert_eq(int(w["tile_size_px"]), 32, "tile size 32 px")
	assert_eq(int(w["active_radius_chunks"]), 1, "3x3 active")
	assert_eq(int(w["generate_radius_chunks"]), 2, "5x5 generated ahead")


func test_every_tile_type_has_a_colour() -> void:
	var colors: Dictionary = GameConfig.section("world")["colors"]
	for tile in range(TileTypes.count()):
		assert_true(colors.has(TileTypes.name_of(tile)), TileTypes.name_of(tile))


func test_only_blocking_tiles_have_collision() -> void:
	var tileset := TilesetBuilder.build(GameConfig.section("world"))
	var source: TileSetAtlasSource = tileset.get_source(TilesetBuilder.ATLAS_SOURCE_ID)
	for tile in range(TileTypes.count()):
		for variant in range(TilesetBuilder.VARIANTS):
			var data := source.get_tile_data(Vector2i(tile, variant), 0)
			var polygons := data.get_collision_polygons_count(0)
			assert_eq(polygons > 0, TileTypes.is_blocking(tile), "%s variant %d" % [TileTypes.name_of(tile), variant])


func test_args_parse_seed() -> void:
	var args := GameArgs.parse(PackedStringArray(["--seed=42", "--smoke", "junk"]))
	assert_eq(GameArgs.seed_from(args), 42)
	assert_true(args.has("smoke"))
	var random_seed := GameArgs.seed_from({})
	assert_between(random_seed, 0, 0x7FFFFFFF)
