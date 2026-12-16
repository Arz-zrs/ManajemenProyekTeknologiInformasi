class_name RoomBase
extends Control
## Base script for each of Grandmother's House rooms.

signal room_change_requested(target_room_path: String)
signal feedback_requested(text: String)
signal dialogue_requested(start_node_id: String)
signal inventory_updated
signal journal_updated

@export var room_id: String = ""
@export var room_name_id: String = ""
@export var room_name_en: String = ""


func _ready() -> void:
	_connect_hotspots(self)
	_refresh_hotspot_states()


func get_localized_room_name() -> String:
	return LocalizationManager.pick(room_name_id, room_name_en)


func _connect_hotspots(root: Node) -> void:
	for child in root.get_children():
		if child is InteractiveHotspot:
			child.interacted.connect(_on_hotspot_interacted)
		if child.get_child_count() > 0:
			_connect_hotspots(child)


func _refresh_hotspot_states() -> void:
	_refresh_hotspot_states_recursive(self)


func _refresh_hotspot_states_recursive(root: Node) -> void:
	for child in root.get_children():
		if child is InteractiveHotspot:
			if child.interaction_type == InteractiveHotspot.InteractionType.PICKUP and child.hide_after_pickup:
				if not child.item_id_to_give.is_empty() and GameState.has_item(child.item_id_to_give):
					child.visible = false
		if child.get_child_count() > 0:
			_refresh_hotspot_states_recursive(child)


func _on_hotspot_interacted(hotspot: InteractiveHotspot) -> void:
	var equipped := GameState.get_equipped_item()

	# Check item usage if player has an item equipped
	if not equipped.is_empty():
		if hotspot.required_item_id.is_empty() or equipped != hotspot.required_item_id:
			var msg := LocalizationManager.pick(hotspot.wrong_item_feedback_id, hotspot.wrong_item_feedback_en)
			if msg.is_empty():
				msg = LocalizationManager.pick(
					"Item ini tidak bisa digunakan di sini.",
					"This item cannot be used here."
				)
			feedback_requested.emit(msg)
			return
		# Matching item used!
		if hotspot.consume_required_item:
			GameState.remove_item(equipped)
			inventory_updated.emit()
		else:
			GameState.equip_item("")
			inventory_updated.emit()
		if not hotspot.required_flag.is_empty():
			GameState.set_flag(hotspot.required_flag, true)

	# Check flag/room lock requirements
	if not hotspot.required_flag.is_empty() and not bool(GameState.get_flag(hotspot.required_flag, false)):
		var locked_msg := LocalizationManager.pick(hotspot.locked_feedback_id, hotspot.locked_feedback_en)
		if locked_msg.is_empty():
			locked_msg = LocalizationManager.pick("Terkunci.", "It's locked.")
		feedback_requested.emit(locked_msg)
		return

	if not hotspot.required_room_id.is_empty() and not GameState.is_room_unlocked(hotspot.required_room_id):
		var room_locked_msg := LocalizationManager.pick(hotspot.locked_feedback_id, hotspot.locked_feedback_en)
		if room_locked_msg.is_empty():
			room_locked_msg = LocalizationManager.pick("Pintu ini masih terkunci.", "This door is still locked.")
		feedback_requested.emit(room_locked_msg)
		return

	# Execute interaction
	match hotspot.interaction_type:
		InteractiveHotspot.InteractionType.INSPECT:
			_handle_inspect(hotspot)
		InteractiveHotspot.InteractionType.PICKUP:
			_handle_pickup(hotspot)
		InteractiveHotspot.InteractionType.DOOR:
			if not hotspot.target_room_path.is_empty():
				room_change_requested.emit(hotspot.target_room_path)
		InteractiveHotspot.InteractionType.DIALOGUE:
			if not hotspot.dialogue_start_id.is_empty():
				dialogue_requested.emit(hotspot.dialogue_start_id)


func _handle_inspect(hotspot: InteractiveHotspot) -> void:
	var msg := LocalizationManager.pick(hotspot.inspect_text_id, hotspot.inspect_text_en)
	if not hotspot.clue_id_to_unlock.is_empty():
		if GameState.add_clue(hotspot.clue_id_to_unlock):
			journal_updated.emit()
	if not msg.is_empty():
		feedback_requested.emit(msg)


func _handle_pickup(hotspot: InteractiveHotspot) -> void:
	if not hotspot.item_id_to_give.is_empty():
		if GameState.add_item(hotspot.item_id_to_give):
			inventory_updated.emit()
		if hotspot.hide_after_pickup:
			hotspot.visible = false
	if not hotspot.clue_id_to_unlock.is_empty():
		if GameState.add_clue(hotspot.clue_id_to_unlock):
			journal_updated.emit()
	var msg := LocalizationManager.pick(hotspot.inspect_text_id, hotspot.inspect_text_en)
	if msg.is_empty() and not hotspot.item_id_to_give.is_empty():
		var item_name := ItemData.get_localized_name(hotspot.item_id_to_give, LocalizationManager.current_locale)
		msg = LocalizationManager.pick("Mendapatkan: %s" % item_name, "Obtained: %s" % item_name)
	if not msg.is_empty():
		feedback_requested.emit(msg)
