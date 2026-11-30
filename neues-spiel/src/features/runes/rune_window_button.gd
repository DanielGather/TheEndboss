class_name RuneWindowButton
extends Button
## Der Knopf im Charakter-Screen, der das Runen-Fenster des Stabs im aktiven Raster öffnet (PRD
## Stäbe/Runen/Passivbaum 5.7). Das Fenster ist ein Popup mit dem `RunePanel`, das dem aktiven Stab
## folgt.

@onready var _popup: PopupPanel = %RunePopup


func _ready() -> void:
	pressed.connect(open)
	GameState.load_state_changed.connect(_on_load_state_changed)
	_show_text()


## Öffnet das Runen-Fenster in der Mitte.
func open() -> void:
	_popup.popup_centered()


func is_open() -> bool:
	return _popup.visible


func get_rune_panel() -> RunePanel:
	return %RunePanel as RunePanel


func _show_text() -> void:
	var game_content := GameState.game_content
	if game_content != null and game_content.runes != null:
		text = game_content.runes.ui.open_button_text


func _on_load_state_changed(_new_state: int) -> void:
	_show_text()
