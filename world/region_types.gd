class_name RegionTypes
extends RefCounted
## Region kinds of generation layer 1. Names match the keys in config/world.json.

enum { TOWN, SUBURB, FOREST, FIELD }

const NAMES: Array[String] = ["town", "suburb", "forest", "field"]


static func count() -> int:
	return NAMES.size()


static func name_of(region: int) -> String:
	return NAMES[region] if region >= 0 and region < NAMES.size() else "unknown"
