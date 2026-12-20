class_name OverviewRenderer
extends RefCounted
## Renders a square of chunks around a centre chunk to an Image, sampling
## one tile every `tiles_per_pixel` tiles. Uses the same generator as the
## game, so what the overview shows is what you will walk on.


static func tile_colors(world_cfg: Dictionary) -> Array[Color]:
	var colors: Array[Color] = []
	var table: Dictionary = world_cfg["colors"]
	for tile in range(TileTypes.count()):
		colors.append(Color(str(table.get(TileTypes.name_of(tile), "#ff00ff"))))
	return colors


static func render(gen: ChunkGenerator, centre_chunk: Vector2i, size_chunks: int,
		tiles_per_pixel: int, colors: Array[Color], grid_color: Color) -> Image:
	var chunk_size := gen.chunk_size
	@warning_ignore("integer_division")
	var px_per_chunk := chunk_size / tiles_per_pixel
	var size_px := size_chunks * px_per_chunk
	var image := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	@warning_ignore("integer_division")
	var first_chunk := centre_chunk - Vector2i(size_chunks / 2, size_chunks / 2)
	var origin := WorldCoords.chunk_origin_tile(first_chunk, chunk_size)
	for py in range(size_px):
		var ty := origin.y + py * tiles_per_pixel
		for px in range(size_px):
			var tx := origin.x + px * tiles_per_pixel
			var c := colors[gen.tile_at(tx, ty)]
			if grid_color.a > 0.0 and (px % px_per_chunk == 0 or py % px_per_chunk == 0):
				c = c.blend(grid_color)
			image.set_pixel(px, py, c)
	return image


## Pixel in an overview image that shows the given world tile.
static func tile_to_pixel(tile: Vector2i, centre_chunk: Vector2i, size_chunks: int,
		chunk_size: int, tiles_per_pixel: int) -> Vector2i:
	@warning_ignore("integer_division")
	var first_chunk := centre_chunk - Vector2i(size_chunks / 2, size_chunks / 2)
	var origin := WorldCoords.chunk_origin_tile(first_chunk, chunk_size)
	return Vector2i(
		WorldCoords.floor_div(tile.x - origin.x, tiles_per_pixel),
		WorldCoords.floor_div(tile.y - origin.y, tiles_per_pixel))
