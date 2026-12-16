extends Control
## Mandatory Content Warning screen shown before the Main Menu.

@export_file("*.tscn") var next_scene_path: String = ""

@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel
@onready var continue_button: Button = %ContinueButton
@onready var quit_button: Button = %QuitButton
@onready var language_button: Button = %LanguageButton
@onready var scene_loader_node = get_tree().root.get_node_or_null(^"SceneLoader")


func _ready() -> void:
	quit_button.visible = not OS.has_feature("web")
	LocalizationManager.language_changed.connect(_on_language_changed)
	_refresh_texts()
	continue_button.grab_focus()


func _on_language_changed(_locale: String) -> void:
	_refresh_texts()


func _refresh_texts() -> void:
	title_label.text = LocalizationManager.t("cw_title")
	body_label.text = LocalizationManager.t("cw_body")
	continue_button.text = LocalizationManager.t("cw_continue")
	quit_button.text = LocalizationManager.t("cw_quit")
	language_button.text = "ID | en" if LocalizationManager.current_locale == "id" else "id | EN"


func _get_target_scene() -> String:
	return MaaacksGameTemplate.get_main_menu_path(next_scene_path)


func _on_language_button_pressed() -> void:
	LocalizationManager.toggle_locale()


func _on_continue_button_pressed() -> void:
	var target := _get_target_scene()
	if scene_loader_node:
		scene_loader_node.load_scene(target)
	else:
		get_tree().change_scene_to_file(target)


func _on_quit_button_pressed() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()
