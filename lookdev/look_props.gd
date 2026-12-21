class_name LookProps
extends RefCounted
## Look test only: trees, ground scatter and stand-in characters as
## low-poly 3D shapes. Placement is hashed from world tiles, so it is the
## same on every run and continues across chunk borders.

const SALT_SCATTER := 311
const SALT_SHAPE := 312


static func material(color: Color, vertex_colors := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	if vertex_colors:
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Trees on TREE tiles of the given area: one trunk and one canopy multimesh.
static func trees(gen: ChunkGenerator, area: Rect2i, cfg: Dictionary) -> Node3D:
	var spots: Array[Vector3] = []
	var scales: Array[float] = []
	for ty in range(area.position.y, area.end.y):
		for tx in range(area.position.x, area.end.x):
			if gen.tile_at(tx, ty) == TileTypes.TREE:
				var j := DetHash.unit(gen.seed_value, tx, ty, SALT_SHAPE)
				spots.append(Vector3(tx + 0.3 + j * 0.4, 0, ty + 0.7 - j * 0.4))
				scales.append(lerpf(float(cfg["canopy_height_min"]), float(cfg["canopy_height_max"]), j))
	var root := Node3D.new()
	root.name = "Trees"
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.18
	trunk.height = float(cfg["trunk_height"])
	trunk.radial_segments = 6
	trunk.material = material(Color(str(cfg["trunk_color"])))
	var canopy := SphereMesh.new()
	canopy.radius = float(cfg["canopy_radius"])
	canopy.height = float(cfg["canopy_radius"]) * 2.0
	canopy.radial_segments = 7
	canopy.rings = 4
	var cm := material(Color.WHITE)
	cm.vertex_color_use_as_albedo = true
	cm.vertex_color_is_srgb = true
	canopy.material = cm
	var base := Color(str(cfg["canopy_color"]))
	root.add_child(_multimesh(trunk, spots, func(i: int) -> Transform3D:
		return Transform3D(Basis(), spots[i] + Vector3(0, trunk.height * 0.5, 0)), Callable()))
	root.add_child(_multimesh(canopy, spots, func(i: int) -> Transform3D:
		var s := scales[i] / 3.0
		return Transform3D(Basis().scaled(Vector3(s, s * 0.9, s)), spots[i] + Vector3(0, scales[i], 0)),
		func(i: int) -> Color: return base.lightened((scales[i] - 3.0) * 0.12)))
	return root


## Bushes and grass tufts on natural ground, by per-type chance.
static func scatter(gen: ChunkGenerator, area: Rect2i, cfg: Dictionary, exclude: Array) -> Node3D:
	var bush_spots: Array[Vector3] = []
	var grass_spots: Array[Vector3] = []
	var bush_chance: Dictionary = cfg["bush_chance"]
	var grass_chance: Dictionary = cfg["grass_chance"]
	for ty in range(area.position.y, area.end.y):
		for tx in range(area.position.x, area.end.x):
			var type_name := TileTypes.name_of(gen.tile_at(tx, ty))
			if not bush_chance.has(type_name) or _excluded(exclude, Vector2i(tx, ty)):
				continue
			var r := DetHash.unit(gen.seed_value, tx, ty, SALT_SCATTER)
			var j := DetHash.unit(gen.seed_value, tx, ty, SALT_SHAPE)
			var p := Vector3(tx + 0.2 + j * 0.6, 0, ty + 0.8 - j * 0.6)
			if r < float(bush_chance[type_name]):
				bush_spots.append(p)
			elif r < float(bush_chance[type_name]) + float(grass_chance[type_name]):
				grass_spots.append(p)
	var root := Node3D.new()
	root.name = "Scatter"
	var bush := SphereMesh.new()
	bush.radius = 0.45
	bush.height = 0.6
	bush.radial_segments = 6
	bush.rings = 3
	bush.material = material(Color(str(cfg["bush_color"])))
	var grass := CylinderMesh.new()
	grass.top_radius = 0.0
	grass.bottom_radius = 0.12
	grass.height = 0.35
	grass.radial_segments = 4
	grass.material = material(Color(str(cfg["grass_color"])))
	root.add_child(_multimesh(bush, bush_spots, func(i: int) -> Transform3D:
		return Transform3D(Basis(), bush_spots[i] + Vector3(0, 0.2, 0)), Callable()))
	root.add_child(_multimesh(grass, grass_spots, func(i: int) -> Transform3D:
		return Transform3D(Basis(), grass_spots[i] + Vector3(0, 0.17, 0)), Callable()))
	return root


## A stand-in character: capsule body and a nose block showing facing.
static func character(cfg_color: String, height: float, radius: float, facing: float) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = height
	cap.material = material(Color(cfg_color))
	body.mesh = cap
	body.position.y = height * 0.5
	root.add_child(body)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.22)
	box.material = material(Color(cfg_color).darkened(0.4))
	nose.mesh = box
	nose.position = Vector3(0, height * 0.82, -radius)
	root.add_child(nose)
	root.rotation.y = facing
	return root


static func _excluded(rects: Array, tile: Vector2i) -> bool:
	for r in rects:
		if (r as Rect2i).has_point(tile):
			return true
	return false


static func _multimesh(mesh: Mesh, spots: Array, xf: Callable, col: Callable) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = col.is_valid()
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		mm.set_instance_transform(i, xf.call(i))
		if col.is_valid():
			mm.set_instance_color(i, col.call(i))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	return inst
