extends GutTest
## 3D ground: smoothed edges, seamless chunk borders, determinism.

func test_uniform_tile_is_not_split() -> void:
	assert_true(TileClipper.uniform(PackedFloat32Array([1, 2, 3, 4])))
	assert_true(TileClipper.uniform(PackedFloat32Array([-1, -2, -3, -4])))
	assert_false(TileClipper.uniform(PackedFloat32Array([1, -2, 3, 4])))


func test_split_follows_the_interpolated_edge() -> void:
	# Field positive on the west, zero line at x = 0.25.
	var c := PackedFloat32Array([1, -3, -3, 1])
	var r := TileClipper.split(TileClipper.square(), c)
	var cut: PackedVector2Array = r[2]
	assert_eq(cut.size(), 2)
	for p in cut:
		assert_almost_eq(p.x, 0.25, 0.0001)
	assert_almost_eq(_area(r[0]), 0.25, 0.0001, "inside area")
	assert_almost_eq(_area(r[1]), 0.75, 0.0001, "outside area")


func test_split_keeps_clockwise_winding() -> void:
	var r := TileClipper.split(TileClipper.square(), PackedFloat32Array([1, -1, -1, -1]))
	for poly: PackedVector2Array in [r[0], r[1]]:
		assert_gt(_signed_area(poly), 0.0, "clockwise seen from above")


func test_saddle_goes_to_the_centre_side() -> void:
	var r := TileClipper.split(TileClipper.square(), PackedFloat32Array([1, -1, 1, -1]))
	assert_eq((r[2] as PackedVector2Array).size(), 0, "no partial cut")
	assert_true((r[0] as PackedVector2Array).is_empty() or (r[1] as PackedVector2Array).is_empty())


func test_fields_match_the_generator_at_tiles() -> void:
	# Field signs at a tile's sample point agree with the tile types, so the
	# drawn ground matches what the generator says is water or road.
	var gen := ChunkGenerator.new(42, GameConfig.section("world"))
	var mismatched := 0
	var total := 0
	for ty in range(-150, 150, 3):
		for tx in range(-150, 150, 3):
			var region := gen.regions.region_at(tx, ty)
			var water := gen.water.water_field(tx, ty, region) > 0.0
			assert_eq(water, gen.water.water_at(tx, ty, region), "water at %d,%d" % [tx, ty])
			var town := gen.regions.region_field(tx, ty, [RegionTypes.TOWN]) > 0.0
			assert_eq(town, region == RegionTypes.TOWN, "town at %d,%d" % [tx, ty])
			# Arterials round their centre line, so a few edge tiles differ.
			if (gen.roads.road_field(tx, ty, region) > 0.0) != gen.roads.road_at(tx, ty, region):
				mismatched += 1
			total += 1
	assert_lt(float(mismatched) / total, 0.01, "road field matches road tiles")


func _signed_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in range(poly.size()):
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


func _area(poly: PackedVector2Array) -> float:
	return absf(_signed_area(poly))


func _builder() -> ChunkBuilder:
	return ChunkBuilder.new(42, GameConfig.section("world"), GameConfig.section("render"))


func test_neighbouring_chunks_meet_without_a_seam() -> void:
	var b := _builder()
	var m := GroundMesher.new(42, b.gen.chunk_size,
			OverviewRenderer.tile_colors(GameConfig.section("world")), GameConfig.section("render")["ground"])
	var n := b.gen.chunk_size + 1
	for pair in [[Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(-1, 2), Vector2i(0, 2)]]:
		var left := m.natural_corner_colors(m.sample_window(b.gen, pair[0]), pair[0])
		var right := m.natural_corner_colors(m.sample_window(b.gen, pair[1]), pair[1])
		for cy in range(n):
			# Left chunk's east column of corners is the right chunk's west column.
			assert_true(left[cy * n + (n - 1)].is_equal_approx(right[cy * n]), "corner row %d of %s" % [cy, pair])
	# Every ground vertex on the border is shared by both chunks.
	var a := b.build(Vector2i(0, 0))
	var c := b.build(Vector2i(1, 0))
	assert_eq(_border(a, 64.0), _border(c, 64.0), "same border vertices")


func _border(build: ChunkBuild, x: float) -> Array:
	var pts := {}
	for v: Vector3 in build.ground[Mesh.ARRAY_VERTEX]:
		if v.x == x and v.y == 0.0:
			pts[v.z] = true
	var out := pts.keys()
	out.sort()
	return out


func test_same_seed_same_chunk() -> void:
	var a := _builder().build(Vector2i(3, -2))
	var b := _builder().build(Vector2i(3, -2))
	assert_eq(a.fingerprint(), b.fingerprint())


func test_water_has_walls_and_trees_have_points() -> void:
	# Seed 42's start area has a river within a few chunks (look test).
	var b := _builder()
	var walls := 0
	var trees := 0
	for chunk in WorldCoords.chunks_in_radius(Vector2i.ZERO, 2):
		var build := b.build(chunk)
		walls += build.walls.size()
		trees += build.tree_points.size()
		@warning_ignore("integer_division")
		var drawn := build.canopies.size() / 16 + build.sprites.size() / 20
		assert_eq(drawn, build.tree_points.size(), "one drawn tree per tree")
	assert_gt(walls, 0, "water edges become collision walls")
	assert_gt(trees, 0, "forests have trees")


func test_sprite_trees_mix_species_and_views() -> void:
	var cfg := GameConfig.section("render").duplicate(true)
	cfg["trees"]["style"] = "sprites"
	var placer := PropPlacer.new(42, cfg)
	var gen := ChunkGenerator.new(42, GameConfig.section("world"))
	var atlas := TreeAtlas.new(str(cfg["trees"]["sprite_atlas"]))
	var seen := {}
	for chunk in [Vector2i(-1, 2), Vector2i(-2, 2), Vector2i(-1, 3)]:
		var props := placer.place(gen.generate_chunk(chunk), chunk, gen.chunk_size)
		var buf: PackedFloat32Array = props["sprites"]
		@warning_ignore("integer_division")
		for i in range(buf.size() / 20):
			var a := int(buf[i * 20 + 16])
			var b := int(buf[i * 20 + 17])
			assert_ne(a, b, "two different views per tree")
			assert_between(a, 0, atlas.cols * atlas.rows - 1)
			seen[a] = true
	assert_gt(seen.size(), atlas.species_count * 2, "most species and views appear")


func test_atlas_covers_every_species_and_view() -> void:
	var atlas := TreeAtlas.new(str(GameConfig.section("render")["trees"]["sprite_atlas"]))
	assert_eq(atlas.species_count, 10)
	assert_eq(atlas.view_count(), 3)
	for s in range(atlas.species_count):
		for p in range(atlas.view_count()):
			var c := atlas.cross_cells(s, p)
			assert_between(float(c[2]), 0.8, 1.0, "trunk base near the cell bottom")


func test_shape_trees_still_work() -> void:
	var cfg := GameConfig.section("render").duplicate(true)
	cfg["trees"]["style"] = "shapes"
	var placer := PropPlacer.new(42, cfg)
	var gen := ChunkGenerator.new(42, GameConfig.section("world"))
	var props := placer.place(gen.generate_chunk(Vector2i(-1, 2)), Vector2i(-1, 2), gen.chunk_size)
	assert_eq((props["sprites"] as PackedFloat32Array).size(), 0)
	@warning_ignore("integer_division")
	assert_eq((props["canopies"] as PackedFloat32Array).size() / 16, (props["tree_points"] as PackedVector2Array).size())
	assert_gt((props["tree_points"] as PackedVector2Array).size(), 0)
