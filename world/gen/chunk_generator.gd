class_name ChunkGenerator
extends RefCounted
## Pure world generation: (seed, tile or chunk coordinate) -> tile ids.
## Holds no state beyond the seed and config, so it is deterministic and
## safe to use from one thread per instance.

const SALT_TREE := 41

var seed_value: int
var chunk_size: int
var regions: RegionMap
var water: WaterMap
var roads: RoadMap
var _tree_chance: float


func _init(p_seed: int, world_cfg: Dictionary) -> void:
	seed_value = p_seed
	chunk_size = int(world_cfg["chunk_size_tiles"])
	regions = RegionMap.new(p_seed, world_cfg)
	water = WaterMap.new(p_seed, world_cfg)
	roads = RoadMap.new(p_seed, world_cfg)
	_tree_chance = float(world_cfg["forest"]["tree_chance"])


## Tile id at a world tile. Layers are applied coarse to fine.
func tile_at(tx: int, ty: int) -> int:
	var region := regions.region_at(tx, ty)
	if roads.road_at(tx, ty, region):
		return TileTypes.ROAD
	if water.water_at(tx, ty, region):
		return TileTypes.WATER
	match region:
		RegionTypes.TOWN:
			return TileTypes.PAVEMENT
		RegionTypes.SUBURB:
			return TileTypes.LAWN
		RegionTypes.FOREST:
			if DetHash.unit(seed_value, tx, ty, SALT_TREE) < _tree_chance:
				return TileTypes.TREE
			return TileTypes.FOREST_FLOOR
		_:
			return TileTypes.FIELD


## All tiles of one chunk, row by row (index = y * chunk_size + x).
func generate_chunk(chunk: Vector2i) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(chunk_size * chunk_size)
	var origin := WorldCoords.chunk_origin_tile(chunk, chunk_size)
	var i := 0
	for y in range(chunk_size):
		for x in range(chunk_size):
			data[i] = tile_at(origin.x + x, origin.y + y)
			i += 1
	return data


## Stable fingerprint of a chunk's tiles, for determinism checks.
static func fingerprint(data: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()
