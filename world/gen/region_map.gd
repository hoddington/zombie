class_name RegionMap
extends RefCounted
## Generation layer 1: regions. A coarse grid of cells, each cell one region
## type picked by weight from the seed; noise warps the cell edges.

const SALT_REGION := 11
const SALT_WARP_X := 12
const SALT_WARP_Y := 13

var cell_tiles: int
var _seed: int
var _warp_tiles: float
var _warp_x := FastNoiseLite.new()
var _warp_y := FastNoiseLite.new()
var _cumulative: Array[float] = []


func _init(seed_value: int, world_cfg: Dictionary) -> void:
	_seed = seed_value
	var cfg: Dictionary = world_cfg["regions"]
	cell_tiles = int(cfg["cell_size_chunks"]) * int(world_cfg["chunk_size_tiles"])
	_warp_tiles = float(cfg["edge_warp_tiles"])
	for pair in [[_warp_x, SALT_WARP_X], [_warp_y, SALT_WARP_Y]]:
		var n: FastNoiseLite = pair[0]
		n.seed = DetHash.mix(seed_value, 0, 0, pair[1]) & 0x7FFFFFFF
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = float(cfg["edge_warp_frequency"])
		n.fractal_octaves = 3
	var weights: Dictionary = cfg["weights"]
	var total := 0.0
	for region_name in RegionTypes.NAMES:
		total += float(weights.get(region_name, 0.0))
	var running := 0.0
	for region_name in RegionTypes.NAMES:
		running += float(weights.get(region_name, 0.0)) / total
		_cumulative.append(running)


## Region type of a whole cell, before edge warping.
func cell_region(cell: Vector2i) -> int:
	var roll := DetHash.unit(_seed, cell.x, cell.y, SALT_REGION)
	for i in range(_cumulative.size()):
		if roll < _cumulative[i]:
			return i
	return _cumulative.size() - 1


## Cell that owns a tile once edges are warped.
func cell_at(tx: int, ty: int) -> Vector2i:
	var wx := tx + _warp_x.get_noise_2d(tx, ty) * _warp_tiles
	var wy := ty + _warp_y.get_noise_2d(tx, ty) * _warp_tiles
	return Vector2i(floori(wx / cell_tiles), floori(wy / cell_tiles))


func region_at(tx: int, ty: int) -> int:
	return cell_region(cell_at(tx, ty))


## Tile at the centre of a cell (unwarped).
func cell_center_tile(cell: Vector2i) -> Vector2i:
	@warning_ignore("integer_division")
	return cell * cell_tiles + Vector2i(cell_tiles / 2, cell_tiles / 2)
