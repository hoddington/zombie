class_name TilesetBuilder
extends RefCounted
## Builds the placeholder TileSet in code: coloured 32 px squares per tile
## type (colours from config/world.json), with collision on blocking tiles.
## Each type has VARIANTS shades (atlas rows) so large areas show movement.
## Swapping in a real asset pack later only replaces this builder.

const ATLAS_SOURCE_ID := 0
const VARIANTS := 2


static func build(world_cfg: Dictionary) -> TileSet:
	var size := int(world_cfg["tile_size_px"])
	var colors := OverviewRenderer.tile_colors(world_cfg)
	var shade := float(world_cfg["tile_variant_shade"])
	var image := Image.create(size * TileTypes.count(), size * VARIANTS, false, Image.FORMAT_RGBA8)
	for tile in range(TileTypes.count()):
		for variant in range(VARIANTS):
			_paint_tile(image, tile, variant, size, colors[tile].lightened(shade * variant))

	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(size, size)
	tileset.add_physics_layer()
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(size, size)
	tileset.add_source(source, ATLAS_SOURCE_ID)
	var half := size * 0.5
	var square := PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for tile in range(TileTypes.count()):
		for variant in range(VARIANTS):
			var coords := Vector2i(tile, variant)
			source.create_tile(coords)
			if TileTypes.is_blocking(tile):
				var data := source.get_tile_data(coords, 0)
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, square)
	return tileset


## Atlas coordinates for a tile type at a world tile (shade picked by hash).
static func atlas_coords(tile: int, world_tile: Vector2i) -> Vector2i:
	return Vector2i(tile, DetHash.mix(0, world_tile.x, world_tile.y, 97) % VARIANTS)


static func _paint_tile(image: Image, tile: int, variant: int, size: int, color: Color) -> void:
	var x0 := tile * size
	var y0 := variant * size
	image.fill_rect(Rect2i(x0, y0, size, size), color)
	match tile:
		TileTypes.TREE:
			# A darker canopy disc, so trees read as obstacles.
			var r := size * 0.42
			var centre := Vector2(size * 0.5, size * 0.5)
			for y in range(size):
				for x in range(size):
					if Vector2(x + 0.5, y + 0.5).distance_to(centre) < r:
						image.set_pixel(x0 + x, y0 + y, color.darkened(0.35))
		TileTypes.ROAD, TileTypes.PAVEMENT:
			# A faint edge so hard surfaces show their grid.
			var edge := color.darkened(0.12)
			image.fill_rect(Rect2i(x0, y0, size, 1), edge)
			image.fill_rect(Rect2i(x0, y0, 1, size), edge)
