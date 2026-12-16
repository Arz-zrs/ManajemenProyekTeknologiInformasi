class_name ItemData
extends Object
## Loads and queries externalized item definitions from res://resources/data/items.json.

const ITEMS_JSON_PATH := "res://resources/data/items.json"
static var _cache: Dictionary = {}
static var _loaded: bool = false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(ITEMS_JSON_PATH):
		push_warning("ItemData: missing %s" % ITEMS_JSON_PATH)
		return
	var file := FileAccess.open(ITEMS_JSON_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_cache = parsed
	else:
		push_warning("ItemData: invalid JSON in %s" % ITEMS_JSON_PATH)


static func reload() -> void:
	_loaded = false
	_cache.clear()
	_ensure_loaded()


static func has_item_def(item_id: String) -> bool:
	_ensure_loaded()
	return item_id in _cache


static func get_item_def(item_id: String) -> Dictionary:
	_ensure_loaded()
	var val: Variant = _cache.get(item_id, {})
	return val if val is Dictionary else {}


static func get_localized_name(item_id: String, locale: String = "id") -> String:
	var d := get_item_def(item_id)
	return str(d.get("name_id" if locale == "id" else "name_en", item_id))


static func get_localized_desc(item_id: String, locale: String = "id") -> String:
	var d := get_item_def(item_id)
	return str(d.get("desc_id" if locale == "id" else "desc_en", ""))


static func get_combination_result(item_a: String, item_b: String) -> String:
	var def_a := get_item_def(item_a)
	if str(def_a.get("combinable_with", "")) == item_b:
		return str(def_a.get("combination_result", ""))
	var def_b := get_item_def(item_b)
	if str(def_b.get("combinable_with", "")) == item_a:
		return str(def_b.get("combination_result", ""))
	return ""
