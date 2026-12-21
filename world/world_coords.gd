class_name WorldCoords
extends RefCounted
## Conversions between world positions, tiles and chunks. One tile is one
## world unit: tile (x, y) covers x..x+1 on the 3D X axis and y..y+1 on Z.
## A "ground" position is a Vector2 of (X, Z). Floor division keeps negative
## coordinates correct: tile -1 belongs to chunk -1, not chunk 0.


static func floor_div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	var q := a / b
	if (a % b != 0) and ((a < 0) != (b < 0)):
		q -= 1
	return q


static func tile_to_chunk(tile: Vector2i, chunk_size: int) -> Vector2i:
	return Vector2i(floor_div(tile.x, chunk_size), floor_div(tile.y, chunk_size))


static func chunk_origin_tile(chunk: Vector2i, chunk_size: int) -> Vector2i:
	return chunk * chunk_size


static func ground_to_tile(ground: Vector2) -> Vector2i:
	return Vector2i(floori(ground.x), floori(ground.y))


static func tile_center(tile: Vector2i) -> Vector2:
	return Vector2(tile) + Vector2(0.5, 0.5)


static func ground_to_chunk(ground: Vector2, chunk_size: int) -> Vector2i:
	return tile_to_chunk(ground_to_tile(ground), chunk_size)


## Ground position (X, Z) of a 3D point.
static func ground_of(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Chebyshev distance: the ring a chunk sits in around a centre chunk.
static func chunk_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## All chunks within radius of centre (a (2r+1)^2 square), nearest first.
static func chunks_in_radius(centre: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for ring in range(radius + 1):
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) == ring:
					result.append(centre + Vector2i(x, y))
	return result
