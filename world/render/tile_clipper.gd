class_name TileClipper
extends RefCounted
## Splits a convex polygon inside one tile along the zero line of a field
## (marching squares with interpolated crossings). Field values inside the
## tile are bilinear between its four corners (NW, NE, SE, SW). Polygons are
## in tile-local coordinates (0..1) and keep the input's winding.


static func bilinear(c: PackedFloat32Array, p: Vector2) -> float:
	return lerpf(lerpf(c[0], c[1], p.x), lerpf(c[3], c[2], p.x), p.y)


## True when all four corners are on the same side (no edge in this tile).
static func uniform(c: PackedFloat32Array) -> bool:
	var s := c[0] > 0.0
	return (c[1] > 0.0) == s and (c[2] > 0.0) == s and (c[3] > 0.0) == s


## Returns [inside, outside, cut] where cut holds the two points of the new
## edge (empty if the field does not cross the polygon). A saddle (more than
## one crossing pair) is not split: the whole polygon goes to the side of its
## centre.
static func split(poly: PackedVector2Array, c: PackedFloat32Array) -> Array:
	var inside := PackedVector2Array()
	var outside := PackedVector2Array()
	var cut := PackedVector2Array()
	var n := poly.size()
	var vals := PackedFloat32Array()
	for p in poly:
		vals.append(bilinear(c, p))
	for i in range(n):
		var a := poly[i]
		var va := vals[i]
		var j := (i + 1) % n
		var vb := vals[j]
		if va > 0.0:
			inside.append(a)
		else:
			outside.append(a)
		if (va > 0.0) != (vb > 0.0):
			var p := a.lerp(poly[j], va / (va - vb))
			inside.append(p)
			outside.append(p)
			cut.append(p)
	if cut.size() > 2:
		var centre := Vector2.ZERO
		for p in poly:
			centre += p
		if bilinear(c, centre / n) > 0.0:
			return [poly, PackedVector2Array(), PackedVector2Array()]
		return [PackedVector2Array(), poly, PackedVector2Array()]
	if inside.size() < 3:
		inside = PackedVector2Array()
	if outside.size() < 3:
		outside = PackedVector2Array()
	return [inside, outside, cut]


## The part of segment a-b where the field is not positive, or empty.
static func outside_part(a: Vector2, b: Vector2, c: PackedFloat32Array) -> PackedVector2Array:
	var va := bilinear(c, a)
	var vb := bilinear(c, b)
	if va > 0.0 and vb > 0.0:
		return PackedVector2Array()
	if va <= 0.0 and vb <= 0.0:
		return PackedVector2Array([a, b])
	var p := a.lerp(b, va / (va - vb))
	return PackedVector2Array([a, p]) if va <= 0.0 else PackedVector2Array([p, b])


const SQUARE := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


static func square() -> PackedVector2Array:
	return PackedVector2Array(SQUARE)
