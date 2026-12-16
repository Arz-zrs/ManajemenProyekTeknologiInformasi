extends CanvasLayer
## Persistent Gameplay HUD: Pause, Room Name, Language, Save, Journal, Inventory Drawer, and Feedback Toast.

signal pause_requested

const INVENTORY_SLOTS := 12

@onready var room_name_label: Label = %RoomNameLabel
@onready var equipped_panel: PanelContainer = %EquippedPanel
@onready var equipped_label: Label = %EquippedLabel
@onready var language_button: Button = %LanguageButton
@onready var save_button: Button = %SaveButton
@onready var journal_button: Button = %JournalButton
@onready var inventory_button: Button = %InventoryButton
@onready var inventory_drawer: PanelContainer = %InventoryDrawer
@onready var inventory_title: Label = %InventoryTitle
@onready var inventory_grid: GridContainer = %InventoryGrid
@onready var journal_panel: Control = %JournalPanel
@onready var inspect_popup: Control = %InspectPopup
@onready var inspect_title_label: Label = %InspectTitleLabel
@onready var inspect_desc_label: Label = %InspectDescLabel
@onready var inspect_use_button: Button = %InspectUseButton
@onready var inspect_close_button: Button = %InspectCloseButton
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var toast_label: Label = %ToastLabel

var _current_room: RoomBase
var _inspected_item_id: String = ""
var _unread_clues: int = 0
var _toast_tween: Tween


func _ready() -> void:
	inventory_drawer.hide()
	journal_panel.hide()
	inspect_popup.hide()
	toast_panel.hide()
	LocalizationManager.language_changed.connect(_on_language_changed)
	refresh_all()


func bind_room(room: RoomBase) -> void:
	_current_room = room
	if not room.feedback_requested.is_connected(show_feedback):
		room.feedback_requested.connect(show_feedback)
	if not room.inventory_updated.is_connected(refresh_inventory):
		room.inventory_updated.connect(refresh_inventory)
	if not room.journal_updated.is_connected(_on_journal_updated):
		room.journal_updated.connect(_on_journal_updated)
	refresh_all()


func _on_language_changed(_locale: String) -> void:
	refresh_all()


func refresh_all() -> void:
	var locale := LocalizationManager.current_locale
	if is_instance_valid(_current_room):
		room_name_label.text = _current_room.get_localized_room_name()
	language_button.text = "ID | en" if locale == "id" else "id | EN"
	save_button.text = LocalizationManager.pick("Simpan", "Save")
	inventory_button.text = LocalizationManager.pick("Tas", "Inventory")
	inventory_title.text = LocalizationManager.pick("Inventaris", "Inventory")
	inspect_use_button.text = LocalizationManager.pick("Pakai", "Use")
	inspect_close_button.text = LocalizationManager.pick("Tutup", "Close")
	_refresh_journal_button()
	refresh_inventory()


func _refresh_journal_button() -> void:
	var base := LocalizationManager.pick("Jurnal", "Journal")
	journal_button.text = "%s (%d)" % [base, _unread_clues] if _unread_clues > 0 else base


func refresh_inventory() -> void:
	var locale := LocalizationManager.current_locale
	var equipped := GameState.get_equipped_item()
	if equipped.is_empty():
		equipped_panel.hide()
	else:
		equipped_panel.show()
		var eq_name := ItemData.get_localized_name(equipped, locale)
		equipped_label.text = LocalizationManager.pick("Dipilih: %s" % eq_name, "Equipped: %s" % eq_name)

	for child in inventory_grid.get_children():
		child.queue_free()

	var gs := GameState.get_or_create_state()
	for i in range(INVENTORY_SLOTS):
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(96, 96)
		slot_btn.clip_text = true
		if i < gs.inventory_items.size():
			var item_id := gs.inventory_items[i]
			slot_btn.text = ItemData.get_localized_name(item_id, locale)
			slot_btn.pressed.connect(_on_inventory_slot_pressed.bind(item_id))
		else:
			slot_btn.text = ""
			slot_btn.disabled = true
		inventory_grid.add_child(slot_btn)


func _on_inventory_slot_pressed(item_id: String) -> void:
	var equipped := GameState.get_equipped_item()
	if not equipped.is_empty() and equipped != item_id:
		var combined := ItemData.get_combination_result(equipped, item_id)
		if not combined.is_empty():
			GameState.remove_item(equipped)
			GameState.remove_item(item_id)
			GameState.add_item(combined)
			GameState.equip_item(combined)
			refresh_inventory()
			var cname := ItemData.get_localized_name(combined, LocalizationManager.current_locale)
			show_feedback(LocalizationManager.pick("Menggabungkan menjadi: %s" % cname, "Combined into: %s" % cname))
			return

	_inspected_item_id = item_id
	var locale := LocalizationManager.current_locale
	inspect_title_label.text = ItemData.get_localized_name(item_id, locale)
	inspect_desc_label.text = ItemData.get_localized_desc(item_id, locale)
	inspect_popup.show()


func _on_journal_updated() -> void:
	_unread_clues += 1
	_refresh_journal_button()
	if journal_panel.visible:
		journal_panel.refresh()


func show_feedback(text: String) -> void:
	if text.is_empty():
		return
	toast_label.text = text
	toast_panel.modulate.a = 1.0
	toast_panel.show()
	if _toast_tween and _toast_tween.is_running():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.0)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(toast_panel.hide)


func _on_pause_button_pressed() -> void:
	pause_requested.emit()


func _on_language_button_pressed() -> void:
	LocalizationManager.toggle_locale()


func _on_save_button_pressed() -> void:
	GameState.save_game()
	show_feedback(LocalizationManager.pick("Progres tersimpan.", "Progress saved."))


func _on_journal_button_pressed() -> void:
	_unread_clues = 0
	_refresh_journal_button()
	journal_panel.refresh()
	journal_panel.show()


func _on_inventory_button_pressed() -> void:
	inventory_drawer.visible = not inventory_drawer.visible


func _on_drawer_close_button_pressed() -> void:
	inventory_drawer.hide()


func _on_unequip_button_pressed() -> void:
	GameState.equip_item("")
	refresh_inventory()


func _on_inspect_use_button_pressed() -> void:
	if not _inspected_item_id.is_empty():
		GameState.equip_item(_inspected_item_id)
		refresh_inventory()
		inspect_popup.hide()
		inventory_drawer.hide()


func _on_inspect_close_button_pressed() -> void:
	inspect_popup.hide()
