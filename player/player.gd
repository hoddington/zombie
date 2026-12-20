class_name Player
extends CharacterBody2D
## The survivor: 8-direction keyboard movement, aims at the mouse.
## Placeholder look: a disc with an aim line (coloured shapes until M2).

## Set by the smoke run to walk without keyboard input. Zero = player control.
var autopilot_direction := Vector2.ZERO
var speed_multiplier := 1.0
var aim_direction := Vector2.RIGHT

var _walk_speed: float
var _radius: float
var _body_color: Color
var _aim_color: Color
var _aim_length: float


func setup(player_cfg: Dictionary) -> void:
	_walk_speed = float(player_cfg["walk_speed_px"])
	_radius = float(player_cfg["collision_radius_px"])
	_body_color = Color(str(player_cfg["body_color"]))
	_aim_color = Color(str(player_cfg["aim_color"]))
	_aim_length = float(player_cfg["aim_length_px"])
	var shape := CircleShape2D.new()
	shape.radius = _radius
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func move_input() -> Vector2:
	if autopilot_direction != Vector2.ZERO:
		return autopilot_direction.normalized()
	# Keyboard gives -1, 0 or 1 per axis: 8 directions, normalised diagonals.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _physics_process(_delta: float) -> void:
	velocity = move_input() * _walk_speed * speed_multiplier
	move_and_slide()


func _process(_delta: float) -> void:
	if autopilot_direction != Vector2.ZERO:
		aim_direction = autopilot_direction.normalized()
	else:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length_squared() > 1.0:
			aim_direction = to_mouse.normalized()
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius, _body_color)
	draw_line(Vector2.ZERO, aim_direction * _aim_length, _aim_color, 2.0)
