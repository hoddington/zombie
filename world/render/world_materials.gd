class_name WorldMaterials
extends RefCounted
## Meshes, materials and collision shapes shared by every chunk view.
## Created once per world from config/render.json.

const OCCLUDER_SHADER := preload("res://world/render/occluder.gdshader")
const TREE_SPRITE_SHADER := preload("res://world/render/tree_sprite.gdshader")

var ground: StandardMaterial3D
var trunk_mesh: CylinderMesh
var canopy_mesh: SphereMesh
var bush_mesh: SphereMesh
var grass_mesh: CylinderMesh
var tree_shape: CylinderShape3D
## Two crossed unit planes for sprite trees (null when trees are shapes).
var sprite_tree_mesh: ArrayMesh = null


func _init(render_cfg: Dictionary) -> void:
	ground = StandardMaterial3D.new()
	ground.vertex_color_use_as_albedo = true
	ground.vertex_color_is_srgb = true
	ground.roughness = 0.95
	ground.cull_mode = BaseMaterial3D.CULL_DISABLED

	var trees: Dictionary = render_cfg["trees"]
	trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = float(trees["trunk_radius"]) * 0.7
	trunk_mesh.bottom_radius = float(trees["trunk_radius"])
	trunk_mesh.height = float(trees["trunk_height"])
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	trunk_mesh.material = occluder(Color(str(trees["trunk_color"])))
	canopy_mesh = SphereMesh.new()
	canopy_mesh.radius = float(trees["canopy_radius"])
	canopy_mesh.height = float(trees["canopy_radius"]) * 2.0
	canopy_mesh.radial_segments = 7
	canopy_mesh.rings = 4
	canopy_mesh.material = occluder(Color(str(trees["canopy_color"])))
	if str(trees["style"]) == "sprites":
		sprite_tree_mesh = _cross_planes(TreeAtlas.new(str(trees["sprite_atlas"])))
	tree_shape = CylinderShape3D.new()
	tree_shape.radius = float(trees["collision_radius"])
	tree_shape.height = float(render_cfg["collision"]["wall_top"]) * 2.0

	var scatter: Dictionary = render_cfg["scatter"]
	bush_mesh = SphereMesh.new()
	bush_mesh.radius = float(scatter["bush_radius"])
	bush_mesh.height = float(scatter["bush_radius"]) * 1.3
	bush_mesh.radial_segments = 6
	bush_mesh.rings = 3
	bush_mesh.material = plain(Color(str(scatter["bush_color"])))
	grass_mesh = CylinderMesh.new()
	grass_mesh.top_radius = 0.0
	grass_mesh.bottom_radius = 0.12
	grass_mesh.height = 0.35
	grass_mesh.radial_segments = 4
	grass_mesh.rings = 1
	grass_mesh.material = plain(Color(str(scatter["grass_color"])))


## Plane A spans X, plane B spans Z; both 1 wide, 1 high, standing on y = 0.
## UV2.x tells the shader which plane a vertex belongs to.
static func _cross_planes(atlas: TreeAtlas) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var normals := PackedVector3Array()
	for plane in range(2):
		var axis := Vector3(1, 0, 0) if plane == 0 else Vector3(0, 0, 1)
		var corners := [-0.5 * axis + Vector3.UP, 0.5 * axis + Vector3.UP, 0.5 * axis, -0.5 * axis]
		var corner_uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in [0, 1, 2, 0, 2, 3]:
			verts.append(corners[i])
			uvs.append(corner_uv[i])
			uv2s.append(Vector2(plane, 0))
			normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new()
	m.shader = TREE_SPRITE_SHADER
	m.set_shader_parameter("atlas", load(atlas.texture_path))
	m.set_shader_parameter("cols", float(atlas.cols))
	m.set_shader_parameter("rows", float(atlas.rows))
	mesh.surface_set_material(0, m)
	return mesh


static func plain(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


## A material that dissolves in front of the player (see occluder.gdshader).
static func occluder(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = OCCLUDER_SHADER
	m.set_shader_parameter("albedo", color)
	return m
