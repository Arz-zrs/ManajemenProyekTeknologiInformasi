extends Control
## Two-page Clue Journal modal displaying all unlocked clues from GameState.

signal closed

@onready var header_label: Label = %HeaderLabel
@onready var clue_list: ItemList = %ClueList
@onready var clue_title_label: Label = %ClueTitleLabel
@onready var clue_location_label: Label = %ClueLocationLabel
@onready var clue_body_label: Label = %ClueBodyLabel
@onready var empty_label: Label = %EmptyLabel

var _clue_ids: Array[String] = []


func _ready() -> void:
	LocalizationManager.language_changed.connect(_on_language_changed)
	refresh()


func _on_language_changed(_locale: String) -> void:
	refresh()


func refresh() -> void:
	var locale := LocalizationManager.current_locale
	header_label.text = LocalizationManager.pick("Jurnal Petunjuk", "Clue Journal")
	clue_list.clear()
	_clue_ids.clear()

	var gs := GameState.get_or_create_state()
	for clue_id in gs.journal_clues:
		_clue_ids.append(clue_id)
		clue_list.add_item(ClueData.get_localized_title(clue_id, locale))

	if _clue_ids.is_empty():
		empty_label.visible = true
		empty_label.text = LocalizationManager.pick(
			"Belum ada petunjuk yang ditemukan.",
			"No clues discovered yet."
		)
		clue_title_label.text = ""
		clue_location_label.text = ""
		clue_body_label.text = ""
	else:
		empty_label.visible = false
		clue_list.select(0)
		_show_clue(0)


func _show_clue(index: int) -> void:
	if index < 0 or index >= _clue_ids.size():
		return
	var clue_id := _clue_ids[index]
	var locale := LocalizationManager.current_locale
	clue_title_label.text = ClueData.get_localized_title(clue_id, locale)
	var loc := ClueData.get_localized_location(clue_id, locale)
	clue_location_label.text = LocalizationManager.pick("Ditemukan di: %s" % loc, "Found at: %s" % loc)
	clue_body_label.text = ClueData.get_localized_body(clue_id, locale)


func _on_clue_list_item_selected(index: int) -> void:
	_show_clue(index)


func _on_close_button_pressed() -> void:
	hide()
	closed.emit()
