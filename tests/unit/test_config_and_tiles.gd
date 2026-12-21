extends GutTest


func test_config_sections_load() -> void:
	for section_name in ["world", "render", "camera", "player", "debug", "smoke"]:
		assert_false(GameConfig.section(section_name).is_empty(), section_name)


func test_design_doc_values() -> void:
	var w := GameConfig.section("world")
	assert_eq(int(w["chunk_size_tiles"]), 64, "chunk size 64x64")
	assert_eq(int(w["active_radius_chunks"]), 1, "3x3 active")
	assert_eq(int(w["generate_radius_chunks"]), 2, "5x5 generated ahead")
	var c := GameConfig.section("camera")
	assert_eq(float(c["pitch_deg"]), 30.0, "camera 30 degrees down")
	assert_eq(float(c["yaw_deg"]), 45.0, "camera on the diagonal")


func test_every_tile_type_has_a_colour() -> void:
	var colors: Dictionary = GameConfig.section("world")["colors"]
	for tile in range(TileTypes.count()):
		assert_true(colors.has(TileTypes.name_of(tile)), TileTypes.name_of(tile))


func test_args_parse_seed() -> void:
	var args := GameArgs.parse(PackedStringArray(["--seed=42", "--smoke", "junk"]))
	assert_eq(GameArgs.seed_from(args), 42)
	assert_true(args.has("smoke"))
	var random_seed := GameArgs.seed_from({})
	assert_between(random_seed, 0, 0x7FFFFFFF)


func test_args_parse_start_tile() -> void:
	assert_eq(GameArgs.tile_from(GameArgs.parse(PackedStringArray(["--at=-40,170"])), "at"), Vector2i(-40, 170))
	assert_null(GameArgs.tile_from({}, "at"))
	assert_null(GameArgs.tile_from({"at": "x,1"}, "at"))
