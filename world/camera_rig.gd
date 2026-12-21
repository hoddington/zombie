class_name CameraRig
extends Node3D
## Orthographic camera at a fixed angle (design doc: 30 degrees down, 45
## degrees diagonal) that follows the player. The mouse wheel steps through
## fixed zoom levels. Also gives screen-relative ground directions for
## movement, the ground point under the mouse, the visible ground rect for
## streaming, and feeds the occlusion fade shader.

var camera := Camera3D.new()
var zoom_index: int

var _cfg: Dictionary
var _levels: Array
var _offset: Vector3
var _margin: float
var _occ_radius: float
var _occ_front: float


func setup(cam_cfg: Dictionary, occlusion_cfg: Dictionary) -> void:
	_cfg = cam_cfg
	_levels = cam_cfg["zoom_levels"]
	zoom_index = clampi(int(cam_cfg["default_zoom_index"]), 0, _levels.size() - 1)
	_margin = float(cam_cfg["visible_margin_tiles"])
	_occ_radius = float(occlusion_cfg["radius"])
	_occ_front = float(occlusion_cfg["min_distance_in_front"])
	var pitch := deg_to_rad(float(cam_cfg["pitch_deg"]))
	var yaw := deg_to_rad(float(cam_cfg["yaw_deg"]))
	_offset = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(cam_cfg["distance"])
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = float(_levels[zoom_index])
	camera.near = 0.5
	camera.far = float(cam_cfg["distance"]) * 3.0
	add_child(camera)


## Moves the camera so `target` is in the centre of the screen.
func follow(target: Vector3) -> void:
	camera.position = target + _offset
	camera.look_at(target, Vector3.UP)
	var to_camera := _offset.normalized()
	RenderingServer.global_shader_parameter_set("occlusion_player", target + Vector3(0, 0.9, 0))
	RenderingServer.global_shader_parameter_set("occlusion_view_dir", to_camera)
	RenderingServer.global_shader_parameter_set("occlusion_radius", _occ_radius)
	RenderingServer.global_shader_parameter_set("occlusion_min_front", _occ_front)


func set_zoom_index(i: int) -> void:
	zoom_index = clampi(i, 0, _levels.size() - 1)
	camera.size = float(_levels[zoom_index])


func zoom_levels_count() -> int:
	return _levels.size()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		set_zoom_index(zoom_index - 1)
	elif event.is_action_pressed("zoom_out"):
		set_zoom_index(zoom_index + 1)


## Ground direction (X, Z) that is "up" on the screen.
func screen_up_ground() -> Vector2:
	return Vector2(-_offset.x, -_offset.z).normalized()


## Ground direction (X, Z) that is "right" on the screen.
func screen_right_ground() -> Vector2:
	var up := screen_up_ground()
	return Vector2(-up.y, up.x)


## Screen input (x right, y down, as Input.get_vector gives it) to a ground direction.
func screen_to_ground(input: Vector2) -> Vector2:
	return screen_right_ground() * input.x - screen_up_ground() * input.y


## World point on the plane y = `height` under a screen position, or null.
func screen_to_plane(screen: Vector2, height: float) -> Variant:
	var origin := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	return Plane(Vector3.UP, height).intersects_ray(origin, dir)


## Ground rect (X, Z) the camera can see at y = 0, grown by a margin for
## tall things whose tops show beyond it.
func visible_ground_rect() -> Rect2:
	var size := get_viewport().get_visible_rect().size
	var rect := Rect2()
	var first := true
	for c in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var hit: Variant = screen_to_plane(c, 0.0)
		if hit == null:
			continue
		var g := Vector2(hit.x, hit.z)
		if first:
			rect = Rect2(g, Vector2.ZERO)
			first = false
		else:
			rect = rect.expand(g)
	return rect.grow(_margin)
