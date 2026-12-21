extends Node3D
## M0.5 look test: renders the seed's start area in 3D from several
## orthographic camera angles and saves one PNG per angle.
##   godot --path . res://lookdev/look_test.tscn -- --out=/abs/dir [--angle=b_iso45] [--lowres]
## Needs a real renderer (not --headless). Values: config/look_test.json.

var _cfg: Dictionary
var _gen: ChunkGenerator
var _spawn: Vector2i
var _camera: Camera3D
var _houses_root: Node3D
var _player_pos: Vector3


func _ready() -> void:
	var args := GameArgs.parse(OS.get_cmdline_user_args())
	_cfg = GameConfig.section("look_test")
	var world_cfg := GameConfig.section("world")
	_gen = ChunkGenerator.new(int(_cfg["seed"]), world_cfg)
	_spawn = SpawnFinder.find_spawn_tile(_gen, world_cfg["spawn"])
	var lowres := args.has("lowres")
	var px: Array = _cfg["render_size"]
	var win := get_window()
	# --lowres keeps the project's 640x360 base resolution (pixel look);
	# otherwise 3D renders at the full window size.
	if not lowres:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.size = Vector2i(int(px[0]), int(px[1]))
	_build_world(world_cfg)
	_build_lighting()
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = float(_cfg["ortho_size_tiles"])
	_camera.far = 400.0
	add_child(_camera)
	_camera.make_current()

	var names: Array = _cfg["angles"].keys()
	if args.has("angle"):
		names = [args["angle"]]
	var out_dir: String = args.get("out", "user://")
	for angle_name in names:
		var a: Dictionary = _cfg["angles"][angle_name]
		_camera.size = float(a.get("ortho_size_tiles", _cfg["ortho_size_tiles"]))
		_place_camera(float(a["pitch_deg"]), float(a["yaw_deg"]))
		for i in range(8):
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.get_width() < int(px[0]):
			img.resize(int(px[0]), int(px[1]), Image.INTERPOLATE_NEAREST)
		var path := "%s/look_%s%s.png" % [out_dir, angle_name, "_lowres" if lowres else ""]
		img.save_png(path)
		print("look_test: %s -> %s" % [a["label"], path])
	get_tree().quit(0)


func _build_world(world_cfg: Dictionary) -> void:
	var colors := OverviewRenderer.tile_colors(world_cfg)
	var ground := LookGround.new(_gen, colors, _cfg["ground"])
	var centre := WorldCoords.tile_to_chunk(_spawn, _gen.chunk_size)
	var mat := LookProps.material(Color.WHITE, true)
	var r := int(_cfg["radius_chunks"])
	for chunk in WorldCoords.chunks_in_radius(centre, r):
		var mi := MeshInstance3D.new()
		mi.name = "Ground_%d_%d" % [chunk.x, chunk.y]
		mi.mesh = ground.build_chunk(chunk)
		mi.material_override = mat
		add_child(mi)
	var cs := _gen.chunk_size
	var area := Rect2i((centre - Vector2i(r, r)) * cs, Vector2i(2 * r + 1, 2 * r + 1) * cs)
	add_child(LookProps.trees(_gen, area, _cfg["trees"]))
	var spots := LookHouses.find_spots(_gen, _spawn, _cfg["houses"])
	var hsz: Array = _cfg["houses"]["size_tiles"]
	var house_rects: Array = []
	for s in spots:
		house_rects.append(Rect2i(s, Vector2i(int(hsz[0]), int(hsz[1]))).grow(1))
	add_child(LookProps.scatter(_gen, area, _cfg["scatter"], house_rects))
	if spots.is_empty():
		push_error("look_test: no lawn spot for houses near spawn")
		_player_pos = Vector3(_spawn.x + 0.5, 0, _spawn.y + 0.5)
	else:
		var hs: Array = _cfg["houses"]["size_tiles"]
		# Player stands in the back room of the first house.
		_player_pos = Vector3(spots[0].x + float(hs[0]) * 0.3, 0, spots[0].y + float(hs[1]) * 0.45)
	var pc: Dictionary = _cfg["player"]
	var player := LookProps.character(str(pc["color"]), float(pc["height"]), float(pc["radius"]), PI * 0.75)
	player.position = _player_pos
	add_child(player)
	var zc: Dictionary = _cfg["zombie"]
	for i in range(int(zc["count"])):
		var z := LookProps.character(str(zc["color"]), float(pc["height"]), float(pc["radius"]), i * 2.1)
		z.position = _player_pos + Vector3(6.0 + i * 2.5, 0, 9.0 - i * 4.0)
		add_child(z)
	_houses_root = Node3D.new()
	_houses_root.set_meta("spots", spots)
	add_child(_houses_root)


func _rebuild_houses(to_camera: Vector3) -> void:
	for c in _houses_root.get_children():
		c.free()
	var spots: Array = _houses_root.get_meta("spots")
	for i in range(spots.size()):
		_houses_root.add_child(LookHouses.build(spots[i], _cfg["houses"], i == 0, _player_pos, to_camera))


func _place_camera(pitch_deg: float, yaw_deg: float) -> void:
	var pitch := deg_to_rad(pitch_deg)
	var yaw := deg_to_rad(yaw_deg)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var target := _player_pos + Vector3(0, 1.0, 0)
	_camera.position = target + dir * float(_cfg["camera_distance"])
	_camera.look_at(target, Vector3.UP)
	_rebuild_houses(Vector3(dir.x, 0, dir.z).normalized())


func _build_lighting() -> void:
	var lc: Dictionary = _cfg["light"]
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(float(lc["pitch_deg"]), float(lc["yaw_deg"]), 0)
	sun.light_energy = float(lc["energy"])
	sun.light_color = Color(str(lc["color"]))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.11, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(str(lc["ambient_color"]))
	env.ambient_light_energy = float(lc["ambient_energy"])
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var layer := CanvasLayer.new()
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform float strength;\nvoid fragment(){ float d = distance(UV, vec2(0.5)); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.35, 0.8, d) * strength); }"
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("strength", float(_cfg["vignette_strength"]))
	vig.material = sm
	layer.add_child(vig)
	add_child(layer)
