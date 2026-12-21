class_name TreeAtlas
extends RefCounted
## The tree sprite atlas (tools/make_tree_atlas.py): which cell holds which
## view of which species, and where each trunk meets the ground. Plain data,
## safe to read from worker threads once loaded.

var cols: int
var rows: int
var species_count: int
var texture_path: String
var _views: Array
var _cells: Dictionary
var _species: Array


## `base_path` without extension: loads base_path.json, texture base_path.png.
func _init(base_path: String) -> void:
	texture_path = base_path + ".png"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(base_path + ".json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("TreeAtlas: cannot read %s.json" % base_path)
		return
	cols = int(parsed["cols"])
	rows = int(parsed["rows"])
	_species = parsed["species"]
	_views = parsed["views"]
	_cells = parsed["cells"]
	species_count = _species.size()


## Atlas cells for one tree: plane A shows view `pair`, plane B the next view
## (1 & 2, 2 & 3, 3 & 1), as the sprite pack intends. Returns
## [cell_a, cell_b, base] where base is plane A's trunk height in the cell.
func cross_cells(species: int, pair: int) -> Array:
	var s: String = _species[species % species_count]
	var a: Dictionary = _cells[s + str(int(_views[pair % _views.size()]))]
	var b: Dictionary = _cells[s + str(int(_views[(pair + 1) % _views.size()]))]
	return [float(a["index"]), float(b["index"]), float(a["base"])]


func view_count() -> int:
	return _views.size()
