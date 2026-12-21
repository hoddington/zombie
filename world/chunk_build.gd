class_name ChunkBuild
extends RefCounted
## Everything a chunk needs to be drawn and walked on, made off the main
## thread: tile ids, ground mesh arrays, water walls, prop buffers.
## Built by ChunkBuilder; turned into nodes by ChunkView.

var chunk: Vector2i
var tiles: PackedByteArray
var ground: Array
var walls: PackedVector3Array
var trunks: PackedFloat32Array
var canopies: PackedFloat32Array
var sprites: PackedFloat32Array
var bushes: PackedFloat32Array
var grass: PackedFloat32Array
var tree_points: PackedVector2Array


## SHA-256 of the drawn data, for determinism checks.
func fingerprint() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for part: PackedByteArray in [tiles,
			PackedVector3Array(ground[Mesh.ARRAY_VERTEX]).to_byte_array(),
			PackedColorArray(ground[Mesh.ARRAY_COLOR]).to_byte_array(),
			canopies.to_byte_array(), sprites.to_byte_array(), grass.to_byte_array()]:
		if not part.is_empty():
			ctx.update(part)
	return ctx.finish().hex_encode()
