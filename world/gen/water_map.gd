class_name WaterMap
extends RefCounted
## Water in generation layer 1: rivers and creeks follow the zero line of a
## noise field (long winding bands); creeks only where a mask allows them,
## so they do not form loops everywhere; lakes are the peaks of another field.

const SALT_RIVER := 21
const SALT_CREEK := 22
const SALT_LAKE := 23
const SALT_CREEK_MASK := 24

var _river := FastNoiseLite.new()
var _creek := FastNoiseLite.new()
var _lake := FastNoiseLite.new()
var _creek_mask := FastNoiseLite.new()
var _river_width: float
var _creek_width: float
var _lake_threshold: float
var _creek_mask_threshold: float
var _town_factor: float


func _init(seed_value: int, world_cfg: Dictionary) -> void:
	var cfg: Dictionary = world_cfg["water"]
	_river_width = float(cfg["river_width"])
	_creek_width = float(cfg["creek_width"])
	_lake_threshold = float(cfg["lake_threshold"])
	_town_factor = float(cfg["town_water_factor"])
	_creek_mask_threshold = float(cfg["creek_mask_threshold"])
	_setup(_river, seed_value, SALT_RIVER, float(cfg["river_frequency"]), FastNoiseLite.FRACTAL_NONE)
	_setup(_creek, seed_value, SALT_CREEK, float(cfg["creek_frequency"]), FastNoiseLite.FRACTAL_NONE)
	_setup(_lake, seed_value, SALT_LAKE, float(cfg["lake_frequency"]), FastNoiseLite.FRACTAL_FBM)
	_setup(_creek_mask, seed_value, SALT_CREEK_MASK, float(cfg["creek_mask_frequency"]), FastNoiseLite.FRACTAL_NONE)


func _setup(n: FastNoiseLite, seed_value: int, salt: int, freq: float, fractal: int) -> void:
	n.seed = DetHash.mix(seed_value, 0, 0, salt) & 0x7FFFFFFF
	n.noise_type = FastNoiseLite.TYPE_PERLIN
	n.frequency = freq
	n.fractal_type = fractal
	n.fractal_octaves = 3


## True when the tile is water. Towns scale water down by town_water_factor.
func water_at(tx: int, ty: int, region: int) -> bool:
	var scale := _town_factor if region == RegionTypes.TOWN else 1.0
	if scale <= 0.0:
		return false
	if absf(_river.get_noise_2d(tx, ty)) < _river_width * scale:
		return true
	if absf(_creek.get_noise_2d(tx, ty)) < _creek_width * scale \
			and _creek_mask.get_noise_2d(tx, ty) > _creek_mask_threshold:
		return true
	return _lake.get_noise_2d(tx, ty) > _lake_threshold / scale


## Continuous water field: positive in water. At integer coordinates its
## sign matches water_at(); in between it lets edges be drawn as contours.
func water_field(x: float, y: float, region: int) -> float:
	var scale := _town_factor if region == RegionTypes.TOWN else 1.0
	if scale <= 0.0:
		return -1.0
	var f := (_river_width * scale - absf(_river.get_noise_2d(x, y))) / _river_width
	var creek := (_creek_width * scale - absf(_creek.get_noise_2d(x, y))) / _creek_width
	var mask := (_creek_mask.get_noise_2d(x, y) - _creek_mask_threshold) * 10.0
	f = maxf(f, minf(creek, mask))
	return maxf(f, (_lake.get_noise_2d(x, y) - _lake_threshold / scale) * 10.0)
