class_name Player
extends CharacterBody3D
## The survivor: 8-direction keyboard movement relative to the screen
## (W moves up the screen), faces the mouse. Placeholder look: a capsule
## with a nose block showing where it faces (low-poly shapes until M2).

## Set by the smoke run and tests to walk without keyboard input: a ground
## direction (X, Z). Zero = player control.
var autopilot_direction := Vector2.ZERO
var speed_multiplier := 1.0
## Ground direction (X, Z) the player faces.
var aim_direction := Vector2(0, -1)
## Turns screen input into ground directions; set by the world. Without a
## rig, input is read as ground directions (tests).
var rig: CameraRig = null

var _walk_speed: float
var _aim_height: float
var _visual := Node3D.new()


func setup(player_cfg: Dictionary) -> void:
	_walk_speed = float(player_cfg["walk_speed"])
	_aim_height = float(player_cfg["aim_height"])
	var radius := float(player_cfg["collision_radius"])
	var height := float(player_cfg["height"])
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height * 0.5
	add_child(collision)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_build_visual(player_cfg, radius, height)


func _build_visual(cfg: Dictionary, radius: float, height: float) -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.material = WorldMaterials.plain(Color(str(cfg["body_color"])))
	body.mesh = cap
	body.position.y = height * 0.5
	_visual.add_child(body)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.24)
	box.material = WorldMaterials.plain(Color(str(cfg["aim_color"])))
	nose.mesh = box
	nose.position = Vector3(0, height * 0.8, -radius)
	_visual.add_child(nose)
	add_child(_visual)


## Ground direction of travel, length 1 or 0.
func move_input() -> Vector2:
	if autopilot_direction != Vector2.ZERO:
		return autopilot_direction.normalized()
	# Keyboard gives -1, 0 or 1 per axis: 8 directions, normalised diagonals.
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if rig:
		return rig.screen_to_ground(input)
	return input


func ground_position() -> Vector2:
	return WorldCoords.ground_of(position)


func _physics_process(_delta: float) -> void:
	var dir := move_input() * _walk_speed * speed_multiplier
	velocity = Vector3(dir.x, 0, dir.y)
	move_and_slide()
	position.y = 0.0


func _process(_delta: float) -> void:
	if autopilot_direction != Vector2.ZERO:
		aim_direction = autopilot_direction.normalized()
	elif rig:
		var hit: Variant = rig.screen_to_plane(get_viewport().get_mouse_position(), _aim_height)
		if hit != null:
			var to_mouse := Vector2(hit.x - position.x, hit.z - position.z)
			if to_mouse.length_squared() > 0.01:
				aim_direction = to_mouse.normalized()
	# The visual's -Z (nose) points along aim_direction.
	_visual.rotation.y = atan2(-aim_direction.x, -aim_direction.y)
