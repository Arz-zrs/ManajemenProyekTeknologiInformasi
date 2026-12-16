class_name GameState
extends Resource

const STATE_NAME: String = "GameState"
const FILE_PATH: String = "res://scripts/game_state.gd"
const BACKUP_JSON_PATH: String = "user://save_backup.json"
const DEFAULT_UNLOCKED_ROOMS: Array[String] = ["foyer", "kitchen", "garden", "bedroom"]

@export var level_states: Dictionary = {}
@export var current_room_path: String = ""
@export var checkpoint_room_path: String = ""
@export var visited_rooms: Array[String] = []
@export var unlocked_rooms: Array[String] = ["foyer", "kitchen", "garden", "bedroom"]
@export var inventory_items: Array[String] = []
@export var equipped_item_id: String = ""
@export var journal_clues: Array[String] = []
@export var story_flags: Dictionary = {}
@export var completed_puzzles: Array[String] = []
@export var triggered_events: Array[String] = []
@export var active_dialogue_checkpoint: String = ""
@export var current_language: String = "id"
@export var saved_unix_time: int = 0
@export var total_games_played: int = 0
@export var play_time: int = 0
@export var total_time: int = 0


# --- Core GlobalState Accessors ---

static func has_game_state() -> bool:
	return GlobalState.has_state(STATE_NAME)


static func get_or_create_state() -> GameState:
	var state := GlobalState.get_or_create_state(STATE_NAME, FILE_PATH)
	if state is GameState:
		return state
	# Fallback recovery if GlobalState returned an unexpected/corrupted resource
	var fresh := GameState.new()
	GlobalState.current.states[STATE_NAME] = fresh
	GlobalState.save()
	return fresh


static func save_game() -> void:
	var gs := get_or_create_state()
	gs.saved_unix_time = int(Time.get_unix_time_from_system())
	if not Engine.is_editor_hint():
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			var loc: Node = tree.root.get_node_or_null(^"LocalizationManager")
			if loc != null:
				gs.current_language = loc.current_locale
	GlobalState.save()
	gs.export_json_backup()


static func validate_save_integrity() -> bool:
	if not has_game_state():
		return false
	var gs := get_or_create_state()
	if gs.current_room_path.is_empty():
		return false
	if not ResourceLoader.exists(gs.current_room_path):
		push_warning("GameState: saved room '%s' no longer exists; resetting save." % gs.current_room_path)
		reset()
		return false
	return true


# --- Maaack Template Compatibility ---

static func get_level_state(level_state_key: String) -> LevelState:
	level_state_key = ResourceUID.ensure_path(level_state_key)
	if not has_game_state():
		return null
	var gs := get_or_create_state()
	if level_state_key.is_empty():
		return null
	if level_state_key in gs.level_states and gs.level_states[level_state_key] is LevelState:
		return gs.level_states[level_state_key]
	var new_level_state := LevelState.new()
	gs.level_states[level_state_key] = new_level_state
	save_game()
	return new_level_state


static func get_current_level_path() -> String:
	if not has_game_state():
		return ""
	return get_or_create_state().current_room_path


static func get_checkpoint_level_path() -> String:
	if not has_game_state():
		return ""
	return get_or_create_state().checkpoint_room_path


static func get_levels_reached() -> int:
	if not has_game_state():
		return 0
	return get_or_create_state().visited_rooms.size()


static func set_checkpoint_level_path(level_path: String) -> void:
	var gs := get_or_create_state()
	gs.checkpoint_room_path = level_path
	if not level_path.is_empty() and level_path not in gs.visited_rooms:
		gs.visited_rooms.append(level_path)
	get_level_state(level_path)
	save_game()


static func set_current_level_path(level_path: String) -> void:
	var gs := get_or_create_state()
	gs.current_room_path = level_path
	if not level_path.is_empty() and level_path not in gs.visited_rooms:
		gs.visited_rooms.append(level_path)
	save_game()


static func start_game() -> void:
	var gs := get_or_create_state()
	gs.total_games_played += 1
	save_game()


static func continue_game() -> void:
	if not validate_save_integrity():
		return
	var gs := get_or_create_state()
	if not gs.checkpoint_room_path.is_empty() and ResourceLoader.exists(gs.checkpoint_room_path):
		gs.current_room_path = gs.checkpoint_room_path
	save_game()


static func reset() -> void:
	var gs := get_or_create_state()
	gs.level_states = {}
	gs.current_room_path = ""
	gs.checkpoint_room_path = ""
	gs.visited_rooms = []
	gs.unlocked_rooms = DEFAULT_UNLOCKED_ROOMS.duplicate()
	gs.inventory_items = []
	gs.equipped_item_id = ""
	gs.journal_clues = []
	gs.story_flags = {}
	gs.completed_puzzles = []
	gs.triggered_events = []
	gs.active_dialogue_checkpoint = ""
	gs.play_time = 0
	gs.total_time = 0
	save_game()


# --- Inventory ---

static func add_item(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	var gs := get_or_create_state()
	if item_id in gs.inventory_items:
		return false
	gs.inventory_items.append(item_id)
	save_game()
	return true


static func remove_item(item_id: String) -> bool:
	var gs := get_or_create_state()
	var idx := gs.inventory_items.find(item_id)
	if idx == -1:
		return false
	gs.inventory_items.remove_at(idx)
	if gs.equipped_item_id == item_id:
		gs.equipped_item_id = ""
	save_game()
	return true


static func has_item(item_id: String) -> bool:
	if not has_game_state():
		return false
	return item_id in get_or_create_state().inventory_items


static func equip_item(item_id: String) -> void:
	var gs := get_or_create_state()
	if item_id.is_empty() or item_id in gs.inventory_items:
		gs.equipped_item_id = item_id


static func get_equipped_item() -> String:
	if not has_game_state():
		return ""
	return get_or_create_state().equipped_item_id


# --- Clue Journal ---

static func add_clue(clue_id: String) -> bool:
	if clue_id.is_empty():
		return false
	var gs := get_or_create_state()
	if clue_id in gs.journal_clues:
		return false
	gs.journal_clues.append(clue_id)
	save_game()
	return true


static func has_clue(clue_id: String) -> bool:
	if not has_game_state():
		return false
	return clue_id in get_or_create_state().journal_clues


# --- Story Flags & Events ---

static func set_flag(flag_id: String, value: Variant) -> void:
	if flag_id.is_empty():
		return
	var gs := get_or_create_state()
	gs.story_flags[flag_id] = value
	save_game()


static func get_flag(flag_id: String, default_value: Variant = null) -> Variant:
	if not has_game_state():
		return default_value
	var gs := get_or_create_state()
	return gs.story_flags.get(flag_id, default_value)


static func mark_event_triggered(event_id: String) -> void:
	if event_id.is_empty():
		return
	var gs := get_or_create_state()
	if event_id not in gs.triggered_events:
		gs.triggered_events.append(event_id)
		save_game()


static func is_event_triggered(event_id: String) -> bool:
	if not has_game_state():
		return false
	return event_id in get_or_create_state().triggered_events


# --- Puzzles & Rooms ---

static func mark_puzzle_solved(puzzle_id: String) -> void:
	if puzzle_id.is_empty():
		return
	var gs := get_or_create_state()
	if puzzle_id not in gs.completed_puzzles:
		gs.completed_puzzles.append(puzzle_id)
		save_game()


static func is_puzzle_solved(puzzle_id: String) -> bool:
	if not has_game_state():
		return false
	return puzzle_id in get_or_create_state().completed_puzzles


static func unlock_room(room_id: String) -> void:
	var gs := get_or_create_state()
	if room_id not in gs.unlocked_rooms:
		gs.unlocked_rooms.append(room_id)
		save_game()


static func is_room_unlocked(room_id: String) -> bool:
	if not has_game_state():
		return room_id in DEFAULT_UNLOCKED_ROOMS
	return room_id in get_or_create_state().unlocked_rooms


# --- Dialogue Checkpoint (Proposal 2.3.4) ---

static func set_dialogue_checkpoint(start_node_id: String) -> void:
	var gs := get_or_create_state()
	gs.active_dialogue_checkpoint = start_node_id
	save_game()


static func clear_dialogue_checkpoint() -> void:
	var gs := get_or_create_state()
	if not gs.active_dialogue_checkpoint.is_empty():
		gs.active_dialogue_checkpoint = ""
		save_game()


static func get_dialogue_checkpoint() -> String:
	if not has_game_state():
		return ""
	return get_or_create_state().active_dialogue_checkpoint


# --- JSON Backup / Recovery ---

func to_dict() -> Dictionary:
	return {
		"current_room_path": current_room_path,
		"checkpoint_room_path": checkpoint_room_path,
		"visited_rooms": visited_rooms,
		"unlocked_rooms": unlocked_rooms,
		"inventory_items": inventory_items,
		"journal_clues": journal_clues,
		"story_flags": story_flags,
		"completed_puzzles": completed_puzzles,
		"triggered_events": triggered_events,
		"active_dialogue_checkpoint": active_dialogue_checkpoint,
		"current_language": current_language,
		"saved_unix_time": saved_unix_time,
	}


func from_dict(data: Dictionary) -> void:
	current_room_path = str(data.get("current_room_path", ""))
	checkpoint_room_path = str(data.get("checkpoint_room_path", ""))
	visited_rooms = _to_string_array(data.get("visited_rooms", []))
	unlocked_rooms = _to_string_array(data.get("unlocked_rooms", DEFAULT_UNLOCKED_ROOMS))
	inventory_items = _to_string_array(data.get("inventory_items", []))
	journal_clues = _to_string_array(data.get("journal_clues", []))
	var flags_val: Variant = data.get("story_flags", {})
	story_flags = flags_val if flags_val is Dictionary else {}
	completed_puzzles = _to_string_array(data.get("completed_puzzles", []))
	triggered_events = _to_string_array(data.get("triggered_events", []))
	active_dialogue_checkpoint = str(data.get("active_dialogue_checkpoint", ""))
	current_language = str(data.get("current_language", "id"))
	saved_unix_time = int(data.get("saved_unix_time", 0))


static func _to_string_array(arr: Variant) -> Array[String]:
	var result: Array[String] = []
	if arr is Array:
		for item in arr:
			result.append(str(item))
	return result


func export_json_backup(path: String = BACKUP_JSON_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	return true


static func import_json_backup(path: String = BACKUP_JSON_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_warning("GameState: backup JSON at %s is corrupted." % path)
		return false
	var gs := get_or_create_state()
	gs.from_dict(parsed)
	GlobalState.save()
	return true
