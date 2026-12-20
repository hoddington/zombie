class_name GameConfig
extends RefCounted
## Loads tunable values from res://config/*.json. Nothing tunable lives in code.

static var _cache: Dictionary = {}
static var _mutex := Mutex.new()


## Returns the parsed JSON dictionary for config/<section_name>.json.
static func section(section_name: String) -> Dictionary:
	_mutex.lock()
	if not _cache.has(section_name):
		_cache[section_name] = _load(section_name)
	var result: Dictionary = _cache[section_name]
	_mutex.unlock()
	return result


static func _load(section_name: String) -> Dictionary:
	var path := "res://config/%s.json" % section_name
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("GameConfig: cannot read %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameConfig: %s is not a JSON object" % path)
		return {}
	return parsed


## Drops the cache so the next read comes from disk (used by tests).
static func reload() -> void:
	_mutex.lock()
	_cache.clear()
	_mutex.unlock()
