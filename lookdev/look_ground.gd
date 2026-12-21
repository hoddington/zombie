class_name LookGround
extends RefCounted
## Look test only: turns one chunk of tile ids into a 3D ground mesh.
## 1 tile = 1 world unit; tile (x, y) covers x..x+1 on X and y..y+1 on Z.
## Every colour and height comes from world tile coordinates, never from
## chunk-local ones, so neighbouring chunks meet without a visible seam.
## Natural ground (lawn, field, forest floor) blends across a few tiles;
## roads, pavement and water keep crisp edges.

const NATURAL := [TileTypes.LAWN, TileTypes.FIELD, TileTypes.FOREST_FLOOR, TileTypes.TREE]

var _gen: ChunkGenerator
var _colors: Array[Color]
var _cfg: Dictionary
var _detail := FastNoiseLite.new()
var _patch := FastNoiseLite.new()
var _patch_color: Color
var _bank_color: Color
var _blend: int
var _water_depth: float


func _init(gen: ChunkGenerator, colors: Array[Color], ground_cfg: Dictionary) -> void:
	_gen = gen
	_colors = colors
	_cfg = ground_cfg
	_blend = int(ground_cfg["blend_radius_tiles"])
	_water_depth = float(ground_cfg["water_depth"])
	_patch_color = Color(str(ground_cfg["patch_color"]))
	_bank_color = Color(str(ground_cfg["bank_color"]))
	_detail.seed = DetHash.mix(gen.seed_value, 0, 0, 301) & 0x7FFFFFFF
	_detail.frequency = float(ground_cfg["noise_frequency"])
	_patch.seed = DetHash.mix(gen.seed_value, 0, 0, 302) & 0x7FFFFFFF
	_patch.frequency = float(ground_cfg["patch_frequency"])
	_patch.fractal_octaves = 3


func build_chunk(chunk: Vector2i) -> ArrayMesh:
	var size := _gen.chunk_size
	var origin := WorldCoords.chunk_origin_tile(chunk, size)
	# Tile ids for the chunk plus a margin, so blending reads across the border.
	var m := _blend + 1
	var span := size + 2 * m
	var tiles := PackedByteArray()
	tiles.resize(span * span)
	for y in range(span):
		for x in range(span):
			tiles[y * span + x] = _gen.tile_at(origin.x + x - m, origin.y + y - m)
	var corner_color := _natural_corner_colors(tiles, span, m, origin)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(size):
		for x in range(size):
			var t := tiles[(y + m) * span + (x + m)]
			var w := Vector2i(origin.x + x, origin.y + y)
			var h := -_water_depth if t == TileTypes.WATER else 0.0
			var cs: Array[Color] = []
			for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				if t in NATURAL:
					cs.append(corner_color[(y + c.y) * (size + 1) + (x + c.x)])
				else:
					cs.append(_tint(_colors[t], w.x + c.x, w.y + c.y, 0.5))
			_quad_flat(st, Vector3(w.x, h, w.y), cs)
			if t == TileTypes.WATER:
				_banks(st, tiles, span, m, x, y, w)
	st.generate_normals()
	return st.commit()


## Colour at every tile corner of the chunk for natural ground: the average
## natural colour in a window around the corner, plus world-space noise.
func _natural_corner_colors(tiles: PackedByteArray, span: int, m: int, origin: Vector2i) -> Array[Color]:
	var size := _gen.chunk_size
	var out: Array[Color] = []
	out.resize((size + 1) * (size + 1))
	for cy in range(size + 1):
		for cx in range(size + 1):
			var acc := Color(0, 0, 0, 0)
			var n := 0
			for dy in range(-_blend, _blend):
				for dx in range(-_blend, _blend):
					var t := tiles[(cy + dy + m) * span + (cx + dx + m)]
					if t in NATURAL:
						var tc := _colors[TileTypes.FOREST_FLOOR] if t == TileTypes.TREE else _colors[t]
						acc += tc
						n += 1
			var base := acc / float(maxi(n, 1)) if n > 0 else _colors[TileTypes.LAWN]
			out[cy * (size + 1) + cx] = _tint(base, origin.x + cx, origin.y + cy, 1.0)
	return out


func _tint(c: Color, wx: int, wy: int, amount: float) -> Color:
	var d := _detail.get_noise_2d(wx, wy) * float(_cfg["noise_strength"]) * amount
	var p := (_patch.get_noise_2d(wx, wy) * 0.5 + 0.5) * float(_cfg["patch_strength"]) * amount
	return c.lerp(_patch_color, p).lightened(maxf(d, 0.0)).darkened(maxf(-d, 0.0))


func _quad_flat(st: SurfaceTool, p: Vector3, cs: Array[Color]) -> void:
	var v := [p, p + Vector3(1, 0, 0), p + Vector3(1, 0, 1), p + Vector3(0, 0, 1)]
	_quad(st, v, cs)


func _quad(st: SurfaceTool, v: Array, cs: Array) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(cs[i])
		st.add_vertex(v[i])


## Vertical earth faces where a water tile meets land.
func _banks(st: SurfaceTool, tiles: PackedByteArray, span: int, m: int, x: int, y: int, w: Vector2i) -> void:
	var d := -_water_depth
	var c := _bank_color
	var cs := [c, c, c.darkened(0.3), c.darkened(0.3)]
	var fx := float(w.x)
	var fz := float(w.y)
	if tiles[(y + m - 1) * span + (x + m)] != TileTypes.WATER:  # north
		_quad(st, [Vector3(fx + 1, 0, fz), Vector3(fx, 0, fz), Vector3(fx, d, fz), Vector3(fx + 1, d, fz)], cs)
	if tiles[(y + m + 1) * span + (x + m)] != TileTypes.WATER:  # south
		_quad(st, [Vector3(fx, 0, fz + 1), Vector3(fx + 1, 0, fz + 1), Vector3(fx + 1, d, fz + 1), Vector3(fx, d, fz + 1)], cs)
	if tiles[(y + m) * span + (x + m - 1)] != TileTypes.WATER:  # west
		_quad(st, [Vector3(fx, 0, fz), Vector3(fx, 0, fz + 1), Vector3(fx, d, fz + 1), Vector3(fx, d, fz)], cs)
	if tiles[(y + m) * span + (x + m + 1)] != TileTypes.WATER:  # east
		_quad(st, [Vector3(fx + 1, 0, fz + 1), Vector3(fx + 1, 0, fz), Vector3(fx + 1, d, fz), Vector3(fx + 1, d, fz + 1)], cs)
