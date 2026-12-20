class_name SpawnFinder
extends RefCounted
## Finds where a new character starts: always in a suburb (design doc,
## layer 1), on a walkable tile, as close to the world origin as possible.


## Returns the spawn tile, or Vector2i.ZERO with an error if none was found.
static func find_spawn_tile(gen: ChunkGenerator, spawn_cfg: Dictionary) -> Vector2i:
	var max_cells := int(spawn_cfg["search_radius_cells"])
	var max_tiles := int(spawn_cfg["search_radius_tiles"])
	for cell in WorldCoords.chunks_in_radius(Vector2i.ZERO, max_cells):
		if gen.regions.cell_region(cell) != RegionTypes.SUBURB:
			continue
		var found: Variant = _nearest_walkable_suburb_tile(gen, gen.regions.cell_center_tile(cell), max_tiles)
		if found != null:
			return found
	push_error("SpawnFinder: no suburb within %d cells of the origin" % max_cells)
	return Vector2i.ZERO


static func _nearest_walkable_suburb_tile(gen: ChunkGenerator, centre: Vector2i, max_tiles: int) -> Variant:
	for offset in WorldCoords.chunks_in_radius(Vector2i.ZERO, max_tiles):
		var t: Vector2i = centre + offset
		if gen.regions.region_at(t.x, t.y) != RegionTypes.SUBURB:
			continue
		if not TileTypes.is_blocking(gen.tile_at(t.x, t.y)):
			return t
	return null
