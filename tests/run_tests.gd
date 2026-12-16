extends SceneTree
## Headless verification script for Hollow Vows.
## Run with: godot --headless --script res://tests/run_tests.gd

var _failures: int = 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		_failures += 1
	else:
		print("PASS: " + msg)


func _init() -> void:
	print("--- Hollow Vows Headless Test Suite ---")
	_test_json_data()
	_test_game_state_roundtrip()
	print("--- Done. Failures: %d ---" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_json_data() -> void:
	_assert(ItemData.has_item_def("grandma_necklace"), "items.json has grandma_necklace")
	_assert(ItemData.has_item_def("grandma_diary"), "items.json has grandma_diary")
	_assert(ItemData.has_item_def("sword_shield_pin"), "items.json has sword_shield_pin")
	_assert(not ItemData.get_localized_name("grandma_diary", "id").is_empty(), "grandma_diary id name non-empty")
	_assert(not ItemData.get_localized_name("grandma_diary", "en").is_empty(), "grandma_diary en name non-empty")

	_assert(ClueData.has_clue_def("clue_outplaced_door"), "clues.json has clue_outplaced_door")
	_assert(ClueData.has_clue_def("clue_grandma_diary"), "clues.json has clue_grandma_diary")
	_assert(ClueData.has_clue_def("clue_mom_phone_call"), "clues.json has clue_mom_phone_call")
	_assert(not ClueData.get_localized_body("clue_outplaced_door", "id").is_empty(), "clue_outplaced_door id body non-empty")
	_assert(not ClueData.get_localized_body("clue_outplaced_door", "en").is_empty(), "clue_outplaced_door en body non-empty")


func _test_game_state_roundtrip() -> void:
	GameState.reset()
	_assert(GameState.add_item("grandma_diary"), "GameState.add_item adds grandma_diary")
	_assert(not GameState.add_item("grandma_diary"), "GameState.add_item prevents duplicate")
	_assert(GameState.has_item("grandma_diary"), "GameState.has_item true after add")
	_assert(GameState.add_clue("clue_grandma_diary"), "GameState.add_clue adds clue_grandma_diary")
	GameState.set_flag("margaret_demeanor", "stoic")
	_assert(GameState.get_flag("margaret_demeanor") == "stoic", "GameState.get_flag returns stoic")
	GameState.set_dialogue_checkpoint("mom_call_01")
	_assert(GameState.get_dialogue_checkpoint() == "mom_call_01", "Dialogue checkpoint saved")

	var test_backup_path := "user://test_backup.json"
	var gs := GameState.get_or_create_state()
	_assert(gs.export_json_backup(test_backup_path), "Export JSON backup succeeded")
	GameState.reset()
	_assert(not GameState.has_item("grandma_diary"), "Reset clears inventory")
	_assert(GameState.import_json_backup(test_backup_path), "Import JSON backup succeeded")
	_assert(GameState.has_item("grandma_diary"), "Import restores inventory")
	_assert(GameState.has_clue("clue_grandma_diary"), "Import restores clues")
	_assert(GameState.get_flag("margaret_demeanor") == "stoic", "Import restores story_flags")
	_assert(GameState.get_dialogue_checkpoint() == "mom_call_01", "Import restores dialogue checkpoint")

	# Corrupted JSON recovery
	var bad_file := FileAccess.open(test_backup_path, FileAccess.WRITE)
	bad_file.store_string("{not valid json")
	bad_file.close()
	_assert(not GameState.import_json_backup(test_backup_path), "Corrupted JSON backup fails safely without crash")
	GameState.reset()
