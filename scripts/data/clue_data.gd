class_name ClueData
extends Object
## Loads and queries externalized clue definitions from res://resources/data/clues.json.

const CLUES_JSON_PATH := "res://resources/data/clues.json"
static var _cache: Dictionary = {}
static var _loaded: bool = false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(CLUES_JSON_PATH):
		push_warning("ClueData: missing %s" % CLUES_JSON_PATH)
		return
	var file := FileAccess.open(CLUES_JSON_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_cache = parsed
	else:
		push_warning("ClueData: invalid JSON in %s" % CLUES_JSON_PATH)


static func reload() -> void:
	_loaded = false
	_cache.clear()
	_ensure_loaded()


static func has_clue_def(clue_id: String) -> bool:
	_ensure_loaded()
	return clue_id in _cache


static func get_clue_def(clue_id: String) -> Dictionary:
	_ensure_loaded()
	var val: Variant = _cache.get(clue_id, {})
	return val if val is Dictionary else {}


static func get_localized_title(clue_id: String, locale: String = "id") -> String:
	var d := get_clue_def(clue_id)
	return str(d.get("title_id" if locale == "id" else "title_en", clue_id))


static func get_localized_body(clue_id: String, locale: String = "id") -> String:
	var d := get_clue_def(clue_id)
	return str(d.get("body_id" if locale == "id" else "body_en", ""))


static func get_localized_location(clue_id: String, locale: String = "id") -> String:
	var d := get_clue_def(clue_id)
	return str(d.get("location_id" if locale == "id" else "location_en", ""))
