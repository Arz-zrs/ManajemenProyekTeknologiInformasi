extends Control

@onready var language_label: Label = %LanguageLabel
@onready var language_option_button: OptionButton = %LanguageOptionButton


func _ready() -> void:
	_refresh_language_ui()
	LocalizationManager.language_changed.connect(_on_language_changed)


func _refresh_language_ui() -> void:
	language_label.text = LocalizationManager.t("opt_language")
	language_option_button.selected = 0 if LocalizationManager.current_locale == "id" else 1


func _on_language_changed(_locale: String) -> void:
	_refresh_language_ui()


func _on_language_option_button_item_selected(index: int) -> void:
	LocalizationManager.set_locale("id" if index == 0 else "en")


func _on_ResetGameControl_reset_confirmed() -> void:
	GameState.reset()
