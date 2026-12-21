class_name SurfaceFields
extends RefCounted
## Continuous fields for the hard surfaces of one chunk, sampled at every
## tile corner: pavement (town region), water and road, each positive inside.
## Tile (x, y)'s generator sample sits at the tile's centre in 3D, so a
## corner at world (X, Z) reads the fields at (X - 0.5, Z - 0.5).

const TOWN_REGIONS := [RegionTypes.TOWN]

var size: int  # corners per row: chunk_size + 1
var town := PackedFloat32Array()
var water := PackedFloat32Array()
var road := PackedFloat32Array()


func _init(gen: ChunkGenerator, chunk: Vector2i) -> void:
	size = gen.chunk_size + 1
	var origin := WorldCoords.chunk_origin_tile(chunk, gen.chunk_size)
	town.resize(size * size)
	water.resize(size * size)
	road.resize(size * size)
	var i := 0
	for cy in range(size):
		for cx in range(size):
			var x := origin.x + cx - 0.5
			var y := origin.y + cy - 0.5
			var region := gen.regions.region_at(roundi(x), roundi(y))
			town[i] = gen.regions.region_field(x, y, TOWN_REGIONS)
			water[i] = gen.water.water_field(x, y, region)
			road[i] = gen.roads.road_field(x, y, region)
			i += 1


## The four corner values of chunk-local tile (x, y) in one field: NW, NE, SE, SW.
func corners(field: PackedFloat32Array, x: int, y: int) -> PackedFloat32Array:
	var i := y * size + x
	return PackedFloat32Array([field[i], field[i + 1], field[i + size + 1], field[i + size]])
