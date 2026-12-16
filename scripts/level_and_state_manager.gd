extends LevelManager

@export var gameplay_hud: CanvasLayer
@export var pause_menu_controller: Node


func _ready() -> void:
	if gameplay_hud != null and pause_menu_controller != null:
		gameplay_hud.pause_requested.connect(pause_menu_controller.pause)
	super._ready()


func set_current_level_path(value: String) -> void:
	super.set_current_level_path(value)
	GameState.set_current_level_path(value)


func set_checkpoint_level_path(value: String) -> void:
	super.set_checkpoint_level_path(value)
	GameState.set_checkpoint_level_path(value)


func get_checkpoint_level_path() -> String:
	var state_level_path := GameState.get_checkpoint_level_path()
	if not state_level_path.is_empty() and ResourceLoader.exists(state_level_path):
		return state_level_path
	if not starting_level_path.is_empty():
		return starting_level_path
	return super.get_checkpoint_level_path()


func _connect_level_signals() -> void:
	super._connect_level_signals()
	_try_connecting_signal_to_level(&"room_change_requested", _on_room_change_requested)
	if current_level is RoomBase and gameplay_hud != null:
		gameplay_hud.bind_room(current_level)


func _on_room_change_requested(target_room_path: String) -> void:
	if target_room_path.is_empty():
		return
	checkpoint_level_path = target_room_path
	load_level(target_room_path)
