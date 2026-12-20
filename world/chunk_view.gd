class_name ChunkView
extends TileMapLayer
## The drawn, collidable form of one chunk. Built a few rows per frame so
## creating it never costs a whole frame.

var chunk: Vector2i
var _data: PackedByteArray
var _chunk_size: int
var _next_row := 0
var _origin_tile: Vector2i


func setup(p_chunk: Vector2i, data: PackedByteArray, p_tileset: TileSet,
		chunk_size: int, tile_size: int) -> void:
	chunk = p_chunk
	_data = data
	_chunk_size = chunk_size
	tile_set = p_tileset
	name = "Chunk_%d_%d" % [chunk.x, chunk.y]
	_origin_tile = WorldCoords.chunk_origin_tile(chunk, chunk_size)
	position = Vector2(_origin_tile * tile_size)


## Fills up to `rows` more rows. Returns true once the chunk is complete.
func build_rows(rows: int) -> bool:
	var end_row := mini(_next_row + rows, _chunk_size)
	for y in range(_next_row, end_row):
		var i := y * _chunk_size
		for x in range(_chunk_size):
			set_cell(Vector2i(x, y), TilesetBuilder.ATLAS_SOURCE_ID,
					TilesetBuilder.atlas_coords(_data[i], _origin_tile + Vector2i(x, y)))
			i += 1
	_next_row = end_row
	return is_complete()


func is_complete() -> bool:
	return _next_row >= _chunk_size


func tile_at_local(local: Vector2i) -> int:
	return _data[local.y * _chunk_size + local.x]
