class_name InteractiveHotspot
extends Control
## Reusable point-and-click hotspot for rooms, with hover highlight and item-use hooks.

signal interacted(hotspot: InteractiveHotspot)

enum InteractionType {
	INSPECT,
	PICKUP,
	DIALOGUE,
	DOOR,
}

@export var hotspot_id: String = ""
@export var interaction_type: InteractionType = InteractionType.INSPECT

@export_group("Display")
@export var label_id: String = ""
@export var label_en: String = ""
@export var hover_tint: Color = Color(1.18, 1.15, 1.08, 1.0)

@export_group("Inspect / Feedback")
@export_multiline var inspect_text_id: String = ""
@export_multiline var inspect_text_en: String = ""
@export var clue_id_to_unlock: String = ""

@export_group("Pickup")
@export var item_id_to_give: String = ""
@export var hide_after_pickup: bool = true

@export_group("Door")
@export_file("*.tscn") var target_room_path: String = ""
@export var required_room_id: String = ""

@export_group("Dialogue")
@export var dialogue_start_id: String = ""

@export_group("Requirements & Puzzle Hooks (Part 2)")
@export var required_item_id: String = ""
@export var consume_required_item: bool = false
@export var required_flag: String = ""
@export var wrong_item_feedback_id: String = ""
@export var wrong_item_feedback_en: String = ""
@export var locked_feedback_id: String = ""
@export var locked_feedback_en: String = ""

var _base_modulate: Color = Color.WHITE
var _hover_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_base_modulate = modulate
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	gui_input.connect(_on_gui_input)


func _on_mouse_entered() -> void:
	if _hover_tween and _hover_tween.is_running():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(self, "modulate", hover_tint, 0.12)


func _on_mouse_exited() -> void:
	if _hover_tween and _hover_tween.is_running():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(self, "modulate", _base_modulate, 0.12)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		interacted.emit(self)
