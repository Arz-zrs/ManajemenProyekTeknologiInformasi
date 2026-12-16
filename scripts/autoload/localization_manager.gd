extends Node
## Manages bilingual localization (Indonesian / English) and persists the player's choice.

signal language_changed(locale: String)

const SUPPORTED_LOCALES := ["id", "en"]
const UI_STRINGS_PATH := "res://resources/data/ui_strings.json"
const CONFIG_SECTION := "Game"
const CONFIG_KEY := "language"

var current_locale: String = "id"
var _ui_strings: Dictionary = {}


func _ready() -> void:
	_load_ui_strings()
	var saved_locale: String = str(PlayerConfig.get_config(CONFIG_SECTION, CONFIG_KEY, "id"))
	if saved_locale not in SUPPORTED_LOCALES:
		saved_locale = "id"
	set_locale(saved_locale, false)


func _load_ui_strings() -> void:
	if not FileAccess.file_exists(UI_STRINGS_PATH):
		push_warning("LocalizationManager: missing %s" % UI_STRINGS_PATH)
		return
	var file := FileAccess.open(UI_STRINGS_PATH, FileAccess.READ)
	if file == null:
		push_warning("LocalizationManager: failed to open %s" % UI_STRINGS_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_ui_strings = parsed
	else:
		push_warning("LocalizationManager: invalid JSON in %s" % UI_STRINGS_PATH)


func set_locale(locale: String, emit: bool = true) -> void:
	if locale not in SUPPORTED_LOCALES:
		push_warning("LocalizationManager: unsupported locale '%s'" % locale)
		return
	current_locale = locale
	TranslationServer.set_locale(locale)
	PlayerConfig.set_config(CONFIG_SECTION, CONFIG_KEY, locale)
	if emit:
		language_changed.emit(locale)


func toggle_locale() -> void:
	set_locale("en" if current_locale == "id" else "id")


func t(key: String) -> String:
	if key in _ui_strings and _ui_strings[key] is Dictionary:
		var entry: Dictionary = _ui_strings[key]
		if current_locale in entry:
			return str(entry[current_locale])
		if "en" in entry:
			return str(entry["en"])
	return key


func pick(text_id: String, text_en: String) -> String:
	return text_id if current_locale == "id" else text_en
