class_name WorldMaterials
extends RefCounted
## Meshes, materials and collision shapes shared by every chunk view.
## Created once per world from config/render.json.

const OCCLUDER_SHADER := preload("res://world/render/occluder.gdshader")

var ground: StandardMaterial3D
var trunk_mesh: CylinderMesh
var canopy_mesh: SphereMesh
var bush_mesh: SphereMesh
var grass_mesh: CylinderMesh
var tree_shape: CylinderShape3D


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
