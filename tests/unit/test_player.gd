extends GutTest
## Player movement, screen-relative directions and collision.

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
	var expected := float(_cfg["walk_speed"]) * 30.0 / Engine.physics_ticks_per_second
	assert_almost_eq(p.position.x, expected, expected * 0.1)
	assert_eq(p.position.y, 0.0, "stays on the ground")


func test_w_moves_up_the_screen() -> void:
	var rig := CameraRig.new()
	rig.setup(GameConfig.section("camera"), GameConfig.section("render")["occlusion"])
	add_child_autofree(rig)
	# Camera on the south-east diagonal: up the screen is north-west.
	var up := rig.screen_to_ground(Vector2(0, -1))
	assert_almost_eq(up.x, -sqrt(0.5), 0.001)
	assert_almost_eq(up.y, -sqrt(0.5), 0.001)
	var right := rig.screen_to_ground(Vector2(1, 0))
	assert_almost_eq(right.x, sqrt(0.5), 0.001, "right is north-east")
	assert_almost_eq(right.y, -sqrt(0.5), 0.001)


func test_wall_blocks_the_player() -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 3, 10)
	cs.shape = box
	cs.position = Vector3(3.5, 0, 0)
	body.add_child(cs)
	add_child_autofree(body)
	var p := _new_player()
	p.position = Vector3(0.5, 0, 0.5)
	add_child_autofree(p)
	p.autopilot_direction = Vector2.RIGHT
	await wait_physics_frames(120)
	assert_lt(p.position.x, 3.0, "stopped before the wall")
	assert_gt(p.position.x, 2.0, "but walked up to it")
