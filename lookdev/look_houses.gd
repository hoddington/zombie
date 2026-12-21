class_name LookHouses
extends RefCounted
## Look test only: stand-in houses, so the look test shows walls with real
## height and the wall cutaway. These are not M1 buildings: M1 places
## templates on plots. Here a house is a box of walls on an all-lawn spot.


## Top-left tiles of up to `count` non-overlapping all-lawn spots near centre.
static func find_spots(gen: ChunkGenerator, centre: Vector2i, cfg: Dictionary) -> Array[Vector2i]:
	var size := Vector2i(int(cfg["size_tiles"][0]), int(cfg["size_tiles"][1]))
	var radius := int(cfg["search_radius_tiles"])
	var out: Array[Vector2i] = []
	for offset in WorldCoords.chunks_in_radius(Vector2i.ZERO, radius):
		var o: Vector2i = centre + offset - size / 2
		var rect := Rect2i(o, size)
		var clash := false
		for r in out:
			if Rect2i(r, size).grow(3).intersects(rect):
				clash = true
				break
		if clash or not _all_lawn(gen, rect.grow(1)):
			continue
		out.append(o)
		if out.size() >= int(cfg["count"]):
			break
	return out


static func _all_lawn(gen: ChunkGenerator, rect: Rect2i) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if gen.tile_at(x, y) != TileTypes.LAWN:
				return false
	return true


## One house. Walls between the camera and `player` are cut down when
## `cutaway` is true (the player is inside), and the roof is left off.
static func build(origin: Vector2i, cfg: Dictionary, cutaway: bool,
		player: Vector3, to_camera: Vector3) -> Node3D:
	var w := float(cfg["size_tiles"][0])
	var d := float(cfg["size_tiles"][1])
	var o := Vector3(origin.x, 0, origin.y)
	var root := Node3D.new()
	root.name = "House_%d_%d" % [origin.x, origin.y]
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(w, 0.06, d)
	floor_box.material = LookProps.material(Color(str(cfg["floor_color"])))
	var fl := MeshInstance3D.new()
	fl.mesh = floor_box
	fl.position = o + Vector3(w * 0.5, 0.03, d * 0.5)
	root.add_child(fl)

	var split := floorf(w * 0.6)
	# Wall segments as [from, to] on the XZ plane, with door gaps.
	var segs := [
		[Vector2(0, 0), Vector2(w, 0)],
		[Vector2(0, 0), Vector2(0, d)],
		[Vector2(w, 0), Vector2(w, d)],
		[Vector2(0, d), Vector2(split - 2, d)], [Vector2(split - 1, d), Vector2(w, d)],
		[Vector2(split, 0), Vector2(split, d * 0.5 - 0.5)], [Vector2(split, d * 0.5 + 0.5), Vector2(split, d)],
	]
	var h := float(cfg["wall_height"])
	var t := float(cfg["wall_thickness"])
	var wall_mat := LookProps.material(Color(str(cfg["wall_color"])))
	var top_mat := LookProps.material(Color(str(cfg["wall_color"])).darkened(0.35))
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var mid := o + Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
		var flat := Vector3(mid.x - player.x, 0, mid.z - player.z)
		var cut := cutaway and flat.dot(to_camera) > 0.3
		var wh := float(cfg["cut_wall_height"]) if cut else h
		var box := BoxMesh.new()
		box.size = Vector3(absf(b.x - a.x) + t, wh, absf(b.y - a.y) + t)
		box.material = top_mat if cut else wall_mat
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position = mid + Vector3(0, wh * 0.5, 0)
		root.add_child(mi)
	if not cutaway:
		var roof := PrismMesh.new()
		roof.size = Vector3(w + 0.6, 1.6, d + 0.6)
		roof.material = LookProps.material(Color(str(cfg["roof_color"])))
		var rm := MeshInstance3D.new()
		rm.mesh = roof
		rm.position = o + Vector3(w * 0.5, h + 0.8, d * 0.5)
		root.add_child(rm)
	return root
