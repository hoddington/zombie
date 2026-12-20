extends GutTest
## Player movement and collision with blocking tiles.

var _cfg: Dictionary


func before_all() -> void:
	_cfg = GameConfig.section("player")


func _new_player() -> Player:
	var p := Player.new()
	p.setup(_cfg)
	return p


func test_diagonal_input_is_normalised() -> void:
	var p := _new_player()
	add_child_autofree(p)
	p.autopilot_direction = Vector2(1, 1)
	assert_almost_eq(p.move_input().length(), 1.0, 0.0001)


func test_walks_at_configured_speed() -> void:
	var p := _new_player()
	add_child_autofree(p)
	p.autopilot_direction = Vector2.RIGHT
	await wait_physics_frames(30)
	var expected := float(_cfg["walk_speed_px"]) * 30.0 / Engine.physics_ticks_per_second
	assert_almost_eq(p.position.x, expected, expected * 0.1)


func test_water_blocks_the_player() -> void:
	var world_cfg := GameConfig.section("world")
	var tile_px := int(world_cfg["tile_size_px"])
	var layer := TileMapLayer.new()
	layer.tile_set = TilesetBuilder.build(world_cfg)
	for y in range(-3, 4):
		layer.set_cell(Vector2i(3, y), TilesetBuilder.ATLAS_SOURCE_ID, Vector2i(TileTypes.WATER, 0))
	add_child_autofree(layer)
	var p := _new_player()
	p.position = Vector2(0.5, 0.5) * tile_px
	add_child_autofree(p)
	p.autopilot_direction = Vector2.RIGHT
	await wait_physics_frames(120)
	assert_lt(p.position.x, 3.0 * tile_px, "stopped before the water tile")
	assert_gt(p.position.x, 2.0 * tile_px, "but walked up to it")
