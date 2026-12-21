class_name PropPlacer
extends RefCounted
## Places trees, bushes and grass for one chunk and writes them straight into
## MultiMesh buffers (safe on a worker thread). Positions are hashed from
## world tiles, so they are the same on every run and across chunk borders.
## Buffer layout per instance: a 3x4 transform, row by row (12 floats), then
## RGBA when the multimesh uses colours.

const SALT_SCATTER := 311
const SALT_JITTER := 312
const SALT_ROT := 313
const SALT_SPECIES := 314
const SALT_PAIR := 315
const SALT_FLIP := 316

var _seed: int
var _trees: Dictionary
var _bush_chance: Dictionary
var _grass_chance: Dictionary
var _atlas: TreeAtlas = null  # null = low-poly shape trees


func _init(seed_value: int, render_cfg: Dictionary) -> void:
	_seed = seed_value
	_trees = render_cfg["trees"]
	_bush_chance = render_cfg["scatter"]["bush_chance"]
	_grass_chance = render_cfg["scatter"]["grass_chance"]
	if str(_trees["style"]) == "sprites":
		_atlas = TreeAtlas.new(str(_trees["sprite_atlas"]))


## Returns {"trunks", "canopies", "sprites", "bushes", "grass": PackedFloat32Array,
## "tree_points": PackedVector2Array}. `tiles` is the chunk's own data.
func place(tiles: PackedByteArray, chunk: Vector2i, chunk_size: int) -> Dictionary:
	var origin := WorldCoords.chunk_origin_tile(chunk, chunk_size)
	var trunks := PackedFloat32Array()
	var canopies := PackedFloat32Array()
	var sprites := PackedFloat32Array()
	var bushes := PackedFloat32Array()
	var grass := PackedFloat32Array()
	var points := PackedVector2Array()
	var jitter := float(_trees["jitter_tiles"])
	var h_min := float(_trees["canopy_height_min"])
	var h_max := float(_trees["canopy_height_max"])
	var trunk_half := float(_trees["trunk_height"]) * 0.5
	var i := 0
	for y in range(chunk_size):
		for x in range(chunk_size):
			var t := tiles[i]
			i += 1
			var tx := origin.x + x
			var ty := origin.y + y
			var j := DetHash.unit(_seed, tx, ty, SALT_JITTER)
			var rot := DetHash.unit(_seed, tx, ty, SALT_ROT) * TAU
			var p := Vector2(tx + 0.5 + (j - 0.5) * jitter, ty + 0.5 + (0.5 - j) * jitter)
			if t == TileTypes.TREE and _atlas:
				_append_sprite(sprites, p, rot, j, tx, ty)
				points.append(p)
				continue
			if t == TileTypes.TREE:
				var h := lerpf(h_min, h_max, j)
				var s := h / 3.0
				_append(trunks, p, 0.0, 1.0, 1.0, trunk_half)
				_append(canopies, p, rot, s, s * 0.9, h)
				var shade := 1.0 + (j - 0.5) * 0.3
				canopies.append_array(PackedFloat32Array([shade, shade, shade, 1.0]))
				points.append(p)
				continue
			var type_name := TileTypes.name_of(t)
			if not _bush_chance.has(type_name):
				continue
			var r := DetHash.unit(_seed, tx, ty, SALT_SCATTER)
			var bush := float(_bush_chance[type_name])
			if r < bush:
				_append(bushes, p, rot, 0.8 + j * 0.4, 0.8 + j * 0.4, 0.2)
			elif r < bush + float(_grass_chance[type_name]):
				_append(grass, p, rot, 0.8 + j * 0.5, 0.8 + j * 0.5, 0.17)
	return {"trunks": trunks, "canopies": canopies, "sprites": sprites, "bushes": bushes, "grass": grass, "tree_points": points}


## A sprite tree: species and view pair picked at random per tree, so the
## forest mixes all of them. Buffer per instance: transform, colour
## (brightness), custom (cell A, cell B, mirror flag, trunk base).
func _append_sprite(buf: PackedFloat32Array, p: Vector2, rot: float, j: float, tx: int, ty: int) -> void:
	var h := lerpf(float(_trees["sprite_height_min"]), float(_trees["sprite_height_max"]),
			DetHash.unit(_seed, tx, ty, SALT_PAIR + 10))
	var species := DetHash.mix(_seed, tx, ty, SALT_SPECIES) % _atlas.species_count
	var pair := DetHash.mix(_seed, tx, ty, SALT_PAIR) % _atlas.view_count()
	var cells := _atlas.cross_cells(species, pair)
	_append(buf, p, rot, h, h, 0.0)
	var shade := 1.0 + (j - 0.5) * float(_trees["sprite_shade_variation"]) * 2.0
	var flip := 1.0 if DetHash.unit(_seed, tx, ty, SALT_FLIP) < 0.5 else 0.0
	buf.append_array(PackedFloat32Array([shade, shade, shade, 1.0, cells[0], cells[1], flip, cells[2]]))


## One instance transform: rotation about Y, scale (s, sy, s), at (p.x, y, p.y).
static func _append(buf: PackedFloat32Array, p: Vector2, rot: float, s: float, sy: float, y: float) -> void:
	var c := cos(rot) * s
	var sn := sin(rot) * s
	buf.append_array(PackedFloat32Array([c, 0.0, sn, p.x, 0.0, sy, 0.0, y, -sn, 0.0, c, p.y]))
