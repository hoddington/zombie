class_name ChunkView
extends Node3D
## The drawn, collidable form of one chunk, made from a ChunkBuild. Built in
## a few steps, one per frame, so creating it never costs a whole frame.

enum Step { GROUND, TREES, SCATTER, COLLISION, DONE }

var chunk: Vector2i
var build_data: ChunkBuild
var _mats: WorldMaterials
var _step := Step.GROUND
var _body := RID()
var _wall_shape: ConcavePolygonShape3D


func setup(p_build: ChunkBuild, mats: WorldMaterials) -> void:
	build_data = p_build
	chunk = p_build.chunk
	_mats = mats
	name = "Chunk_%d_%d" % [chunk.x, chunk.y]


## Runs up to `steps` more build steps. Returns true once the chunk is complete.
func build_steps(steps: int) -> bool:
	for i in range(steps):
		if is_complete():
			break
		_run_step(_step)
		_step += 1
	return is_complete()


func is_complete() -> bool:
	return _step >= Step.DONE


func _run_step(step: int) -> void:
	match step:
		Step.GROUND:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, build_data.ground)
			var mi := MeshInstance3D.new()
			mi.name = "Ground"
			mi.mesh = mesh
			mi.material_override = _mats.ground
			add_child(mi)
		Step.TREES:
			_add_multimesh("Trunks", _mats.trunk_mesh, build_data.trunks, false)
			_add_multimesh("Canopies", _mats.canopy_mesh, build_data.canopies, true)
			_add_multimesh("SpriteTrees", _mats.sprite_tree_mesh, build_data.sprites, true, true)
		Step.SCATTER:
			_add_multimesh("Bushes", _mats.bush_mesh, build_data.bushes, false)
			_add_multimesh("Grass", _mats.grass_mesh, build_data.grass, false)
		Step.COLLISION:
			_add_collision()


func _add_multimesh(node_name: String, mesh: Mesh, buffer: PackedFloat32Array,
		colors: bool, custom := false) -> void:
	var stride := 12 + (4 if colors else 0) + (4 if custom else 0)
	@warning_ignore("integer_division")
	var count := buffer.size() / stride
	if count == 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	mm.buffer = buffer
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	add_child(inst)


## Trees as one shared cylinder shape, water edges as one trimesh of walls.
## Added straight to the physics server: hundreds of trees per chunk would
## cost a frame as separate nodes.
func _add_collision() -> void:
	_body = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(_body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(_body, get_world_3d().space)
	var tree_rid := _mats.tree_shape.get_rid()
	for p in build_data.tree_points:
		PhysicsServer3D.body_add_shape(_body, tree_rid, Transform3D(Basis(), Vector3(p.x, 0.0, p.y)))
	if not build_data.walls.is_empty():
		_wall_shape = ConcavePolygonShape3D.new()
		_wall_shape.backface_collision = true
		_wall_shape.set_faces(build_data.walls)
		PhysicsServer3D.body_add_shape(_body, _wall_shape.get_rid())


func has_collision() -> bool:
	return _body.is_valid()


func _exit_tree() -> void:
	if _body.is_valid():
		PhysicsServer3D.free_rid(_body)
		_body = RID()
