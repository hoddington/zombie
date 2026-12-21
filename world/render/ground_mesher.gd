class_name GroundMesher
extends RefCounted
## Builds the 3D ground of one chunk as mesh arrays (safe on a worker thread:
## no nodes, no rendering calls). Everything is computed from world tile
## coordinates, so two chunks agree exactly where they meet.
## Natural ground blends its colour over a few tiles. Pavement, water and
## roads are drawn from continuous fields (SurfaceFields), split per tile
## along their contours (TileClipper), so edges are smooth curves, not tile
## steps. Water sits lower, with earth banks; the banks double as collision
## walls.

const NATURAL := -1
const NATURAL_TILES := [TileTypes.LAWN, TileTypes.FIELD, TileTypes.FOREST_FLOOR, TileTypes.TREE]


## Growing mesh data. Members, not locals: packed arrays copy on assignment.
class Accum:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var walls := PackedVector3Array()
	var wall_bottom := 0.0
	var wall_top := 0.0

var chunk_size: int
var margin: int
var _colors: Array[Color]
var _blend: int
var _water_depth: float
var _hard_tint: float
var _noise_strength: float
var _patch_strength: float
var _patch_color: Color
var _bank_color: Color
var _detail := FastNoiseLite.new()
var _patch := FastNoiseLite.new()


func _init(seed_value: int, p_chunk_size: int, colors: Array[Color], ground_cfg: Dictionary) -> void:
	chunk_size = p_chunk_size
	_colors = colors
	_blend = int(ground_cfg["blend_radius_tiles"])
	margin = _blend
	_water_depth = float(ground_cfg["water_depth"])
	_hard_tint = float(ground_cfg["hard_tint_amount"])
	_noise_strength = float(ground_cfg["noise_strength"])
	_patch_strength = float(ground_cfg["patch_strength"])
	_patch_color = Color(str(ground_cfg["patch_color"]))
	_bank_color = Color(str(ground_cfg["bank_color"]))
	_detail.seed = DetHash.mix(seed_value, 0, 0, 301) & 0x7FFFFFFF
	_detail.frequency = float(ground_cfg["noise_frequency"])
	_patch.seed = DetHash.mix(seed_value, 0, 0, 302) & 0x7FFFFFFF
	_patch.frequency = float(ground_cfg["patch_frequency"])
	_patch.fractal_octaves = 3


## Tile ids of a chunk plus `margin` tiles around it, row by row.
func sample_window(gen: ChunkGenerator, chunk: Vector2i) -> PackedByteArray:
	var origin := WorldCoords.chunk_origin_tile(chunk, chunk_size)
	var span := chunk_size + 2 * margin
	var out := PackedByteArray()
	out.resize(span * span)
	var i := 0
	for y in range(span):
		for x in range(span):
			out[i] = gen.tile_at(origin.x + x - margin, origin.y + y - margin)
			i += 1
	return out


## Returns {"ground": mesh arrays, "walls": PackedVector3Array of collision
## triangles along water edges}.
func build(gen: ChunkGenerator, chunk: Vector2i, wall_bottom: float, wall_top: float) -> Dictionary:
	var origin := WorldCoords.chunk_origin_tile(chunk, chunk_size)
	var corner := natural_corner_colors(sample_window(gen, chunk), chunk)
	var fields := SurfaceFields.new(gen, chunk)
	var out := Accum.new()
	out.wall_bottom = wall_bottom
	out.wall_top = wall_top
	var n := chunk_size + 1
	for y in range(chunk_size):
		for x in range(chunk_size):
			var base := Vector2(origin.x + x, origin.y + y)
			var nat := [corner[y * n + x], corner[y * n + x + 1], corner[(y + 1) * n + x + 1], corner[(y + 1) * n + x]]
			var ct := fields.corners(fields.town, x, y)
			var cw := fields.corners(fields.water, x, y)
			var cr := fields.corners(fields.road, x, y)
			if TileClipper.uniform(ct) and TileClipper.uniform(cw) and TileClipper.uniform(cr):
				_emit(out, TileClipper.square(), _surface(ct[0], cw[0], cr[0]), base, nat)
			else:
				_emit_split_tile(out, base, nat, ct, cw, cr)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out.verts
	arrays[Mesh.ARRAY_NORMAL] = out.normals
	arrays[Mesh.ARRAY_COLOR] = out.colors
	return {"ground": arrays, "walls": out.walls}


## Surface of a point from its field values: road over water over pavement.
static func _surface(t: float, w: float, r: float) -> int:
	if r > 0.0:
		return TileTypes.ROAD
	if w > 0.0:
		return TileTypes.WATER
	return TileTypes.PAVEMENT if t > 0.0 else NATURAL


## A tile crossed by one or more surface edges: split by town, then water,
## then road. Banks run along water edges not covered by road, and along road
## edges that cross water (bridges).
func _emit_split_tile(out: Accum, base: Vector2, nat: Array, ct: PackedFloat32Array,
		cw: PackedFloat32Array, cr: PackedFloat32Array) -> void:
	var by_town := TileClipper.split(TileClipper.square(), ct)
	for k in range(2):
		var poly: PackedVector2Array = by_town[k]
		if poly.is_empty():
			continue
		var by_water := TileClipper.split(poly, cw)
		var cut: PackedVector2Array = by_water[2]
		if cut.size() == 2:
			var seg := TileClipper.outside_part(cut[0], cut[1], cr)
			if seg.size() == 2:
				_bank(out, base + seg[0], base + seg[1])
		for m in range(2):
			var part: PackedVector2Array = by_water[m]
			if part.is_empty():
				continue
			var t := TileTypes.WATER if m == 0 else (TileTypes.PAVEMENT if k == 0 else NATURAL)
			var by_road := TileClipper.split(part, cr)
			_emit(out, by_road[0], TileTypes.ROAD, base, nat)
			_emit(out, by_road[1], t, base, nat)
			var rcut: PackedVector2Array = by_road[2]
			if t == TileTypes.WATER and rcut.size() == 2:
				_bank(out, base + rcut[0], base + rcut[1])


## Fan-triangulates a convex tile-local polygon of one surface.
func _emit(out: Accum, poly: PackedVector2Array, t: int, base: Vector2, nat: Array) -> void:
	if poly.size() < 3:
		return
	var h := -_water_depth if t == TileTypes.WATER else 0.0
	for i in range(1, poly.size() - 1):
		for p in [poly[0], poly[i], poly[i + 1]]:
			var w: Vector2 = base + p
			out.verts.append(Vector3(w.x, h, w.y))
			out.normals.append(Vector3.UP)
			if t == NATURAL:
				out.colors.append((nat[0] as Color).lerp(nat[1], p.x).lerp((nat[3] as Color).lerp(nat[2], p.x), p.y))
			else:
				out.colors.append(_tint(_colors[t], w, _hard_tint))


## An earth bank from ground level down to the water, plus a collision wall.
func _bank(out: Accum, a: Vector2, b: Vector2) -> void:
	if a.distance_squared_to(b) < 1e-8:
		return
	var d := -_water_depth
	var along := (b - a).normalized()
	var nrm := Vector3(-along.y, 0, along.x)
	var dark := _bank_color.darkened(0.3)
	for v in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, d, b.y),
			Vector3(a.x, 0, a.y), Vector3(b.x, d, b.y), Vector3(a.x, d, a.y)]:
		out.verts.append(v)
		out.normals.append(nrm)
		out.colors.append(_bank_color if v.y == 0.0 else dark)
	var lo := out.wall_bottom
	var hi := out.wall_top
	out.walls.append_array(PackedVector3Array([Vector3(a.x, hi, a.y), Vector3(b.x, hi, b.y), Vector3(b.x, lo, b.y),
			Vector3(a.x, hi, a.y), Vector3(b.x, lo, b.y), Vector3(a.x, lo, a.y)]))


## Natural ground colour at every tile corner of the chunk, row by row
## ((chunk_size + 1) per row): the average
## natural colour of the 2*blend square of tiles around the corner (summed
## area table), plus world-space noise.
func natural_corner_colors(window: PackedByteArray, chunk: Vector2i) -> PackedColorArray:
	var span := chunk_size + 2 * margin
	var origin := WorldCoords.chunk_origin_tile(chunk, chunk_size)
	var side := span + 1
	# Integer sums (8-bit colour channels), so the result is exact and two
	# chunks compute bit-identical colours on their shared border.
	var sat := PackedInt32Array()
	sat.resize(side * side * 4)
	for y in range(span):
		for x in range(span):
			var t := window[y * span + x]
			var c := Color(0, 0, 0)
			var n := 0
			if t in NATURAL_TILES:
				c = _colors[TileTypes.FOREST_FLOOR] if t == TileTypes.TREE else _colors[t]
				n = 1
			var o := ((y + 1) * side + (x + 1)) * 4
			var up := (y * side + (x + 1)) * 4
			var left := ((y + 1) * side + x) * 4
			var diag := (y * side + x) * 4
			sat[o] = c.r8 + sat[up] - sat[diag] + sat[left]
			sat[o + 1] = c.g8 + sat[up + 1] - sat[diag + 1] + sat[left + 1]
			sat[o + 2] = c.b8 + sat[up + 2] - sat[diag + 2] + sat[left + 2]
			sat[o + 3] = n + sat[up + 3] - sat[diag + 3] + sat[left + 3]
	var out := PackedColorArray()
	out.resize((chunk_size + 1) * (chunk_size + 1))
	var fallback := _colors[TileTypes.LAWN]
	for cy in range(chunk_size + 1):
		for cx in range(chunk_size + 1):
			# Window rows/cols [c - blend, c + blend) in window coordinates.
			var x0 := cx + margin - _blend
			var y0 := cy + margin - _blend
			var x1 := cx + margin + _blend
			var y1 := cy + margin + _blend
			var s := [0, 0, 0, 0]
			for k in range(4):
				s[k] = sat[(y1 * side + x1) * 4 + k] - sat[(y0 * side + x1) * 4 + k] \
						- sat[(y1 * side + x0) * 4 + k] + sat[(y0 * side + x0) * 4 + k]
			var base := fallback
			if s[3] > 0:
				var k: float = 255.0 * s[3]
				base = Color(s[0] / k, s[1] / k, s[2] / k)
			out[cy * (chunk_size + 1) + cx] = _tint(base, Vector2(origin.x + cx, origin.y + cy), 1.0)
	return out


func _tint(c: Color, w: Vector2, amount: float) -> Color:
	var d := _detail.get_noise_2d(w.x, w.y) * _noise_strength * amount
	var p := (_patch.get_noise_2d(w.x, w.y) * 0.5 + 0.5) * _patch_strength * amount
	return c.lerp(_patch_color, p).lightened(maxf(d, 0.0)).darkened(maxf(-d, 0.0))
