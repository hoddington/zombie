class_name RoadMap
extends RefCounted
## Generation layer 2: roads. Arterial roads run through every region cell,
## one north-south and one east-west, gently winding, so every town is
## connected to every other. Towns and suburbs add a grid of local streets.
## Plots along roads arrive with buildings in M1.

const SALT_WOBBLE := 31

var _cell_tiles: int
var _arterial_width: int
var _wobble_tiles: float
var _street_width: int
var _street_spacing: Dictionary = {}
var _wobble := FastNoiseLite.new()


func _init(seed_value: int, world_cfg: Dictionary) -> void:
	var cfg: Dictionary = world_cfg["roads"]
	_cell_tiles = int(world_cfg["regions"]["cell_size_chunks"]) * int(world_cfg["chunk_size_tiles"])
	_arterial_width = int(cfg["arterial_width_tiles"])
	_wobble_tiles = float(cfg["arterial_wobble_tiles"])
	_street_width = int(cfg["street_width_tiles"])
	var spacing: Dictionary = cfg["street_spacing_tiles"]
	for region in range(RegionTypes.count()):
		var key := RegionTypes.name_of(region)
		if spacing.has(key):
			_street_spacing[region] = int(spacing[key])
	_wobble.seed = DetHash.mix(seed_value, 0, 0, SALT_WOBBLE) & 0x7FFFFFFF
	_wobble.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_wobble.frequency = float(cfg["arterial_wobble_frequency"])
	_wobble.fractal_type = FastNoiseLite.FRACTAL_NONE


## X of the north-south arterial in cell column `column` at row ty.
func vertical_arterial_x(column: int, ty: int) -> int:
	@warning_ignore("integer_division")
	var base := column * _cell_tiles + _cell_tiles / 2
	return base + roundi(_wobble.get_noise_2d(column * 1009.0, ty) * _wobble_tiles)


## Y of the east-west arterial in cell row `row` at column tx.
func horizontal_arterial_y(row: int, tx: int) -> int:
	@warning_ignore("integer_division")
	var base := row * _cell_tiles + _cell_tiles / 2
	return base + roundi(_wobble.get_noise_2d(tx, row * 1013.0 + 500000.0) * _wobble_tiles)


func is_arterial(tx: int, ty: int) -> bool:
	@warning_ignore("integer_division")
	var half := _arterial_width / 2
	var column := WorldCoords.floor_div(tx, _cell_tiles)
	var dx := tx - vertical_arterial_x(column, ty) + half
	if dx >= 0 and dx < _arterial_width:
		return true
	var row := WorldCoords.floor_div(ty, _cell_tiles)
	var dy := ty - horizontal_arterial_y(row, tx) + half
	return dy >= 0 and dy < _arterial_width


func is_street(tx: int, ty: int, region: int) -> bool:
	if not _street_spacing.has(region):
		return false
	var spacing: int = _street_spacing[region]
	return posmod(tx, spacing) < _street_width or posmod(ty, spacing) < _street_width


func road_at(tx: int, ty: int, region: int) -> bool:
	return is_street(tx, ty, region) or is_arterial(tx, ty)


## Continuous road field: positive on a road, in tiles from the road edge.
## Uses the unrounded arterial centre line, so winding roads have smooth
## edges when drawn. Close to road_at() at integer coordinates.
func road_field(x: float, y: float, region: int) -> float:
	var w := float(_arterial_width)
	@warning_ignore("integer_division")
	var offset := -float(_arterial_width / 2) + (w - 1.0) * 0.5
	var column := floori(x / _cell_tiles)
	var cx := column * _cell_tiles + _cell_tiles * 0.5 + _wobble.get_noise_2d(column * 1009.0, y) * _wobble_tiles
	var f := w * 0.5 - absf(x - (cx + offset))
	var row := floori(y / _cell_tiles)
	var cy := row * _cell_tiles + _cell_tiles * 0.5 + _wobble.get_noise_2d(x, row * 1013.0 + 500000.0) * _wobble_tiles
	f = maxf(f, w * 0.5 - absf(y - (cy + offset)))
	var sw := float(_street_width)
	if _street_spacing.has(region):
		var s := float(_street_spacing[region])
		for v in [x, y]:
			var centre: float = roundf((v - (sw - 1.0) * 0.5) / s) * s + (sw - 1.0) * 0.5
			f = maxf(f, sw * 0.5 - absf(v - centre))
	return f
