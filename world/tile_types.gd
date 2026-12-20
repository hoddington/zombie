class_name TileTypes
extends RefCounted
## Ground tile ids stored in chunk data (one byte per tile).
## The order is part of the chunk data format: append new types at the end.

enum { LAWN, PAVEMENT, FIELD, FOREST_FLOOR, TREE, WATER, ROAD }

const NAMES: Array[String] = [
	"lawn", "pavement", "field", "forest_floor", "tree", "water", "road",
]
const BLOCKING: Array[int] = [TREE, WATER]


static func count() -> int:
	return NAMES.size()


static func is_blocking(tile: int) -> bool:
	return tile in BLOCKING


static func name_of(tile: int) -> String:
	return NAMES[tile] if tile >= 0 and tile < NAMES.size() else "unknown"
