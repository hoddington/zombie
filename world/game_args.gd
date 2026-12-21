class_name GameArgs
extends RefCounted
## Command-line options after "--", e.g. godot --path . -- --seed=42 --smoke


static func parse(args: PackedStringArray) -> Dictionary:
	var out := {}
	for a in args:
		if not a.begins_with("--"):
			continue
		var parts := a.substr(2).split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else ""
	return out


## Seed from --seed=N, else a fresh random seed for a new world.
static func seed_from(args: Dictionary) -> int:
	if args.has("seed") and str(args["seed"]).is_valid_int():
		return int(args["seed"])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi() & 0x7FFFFFFF


## Tile from an option like --at=-40,170, or null if absent or malformed.
static func tile_from(args: Dictionary, key: String) -> Variant:
	if not args.has(key):
		return null
	var parts := str(args[key]).split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return null
	return Vector2i(int(parts[0]), int(parts[1]))
