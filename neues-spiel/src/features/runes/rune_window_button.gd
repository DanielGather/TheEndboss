class_name RuneWindowButton
extends Button
## Der Knopf im Charakter-Screen, der das Runen-Fenster des Stabs im aktiven Raster öffnet (PRD
## Stäbe/Runen/Passivbaum 5.7). Das Fenster ist ein `UiModal` mit dem `RunePanel`, das dem aktiven
## Stab folgt; seit PRD GUI-Untermenüs P1 öffnet dort ein Klick auf einen Platz „Rune wählen“.

@onready var _modal: UiModal = %Modal


func _ready() -> void:
	pressed.connect(open)
	GameState.load_state_changed.connect(_on_load_state_changed)
	_show_text()


## Öffnet das Runen-Fenster in der Mitte, die Tastatur steht dann auf dem ersten Platz.
func open() -> void:
	_modal.open()
	get_rune_panel().grab_start_focus()


func is_open() -> bool:
	return _modal.is_open()


func get_rune_panel() -> RunePanel:
	return %RunePanel as RunePanel


func _show_text() -> void:
	var game_content := GameState.game_content
	if game_content != null and game_content.runes != null:
		text = game_content.runes.ui.open_button_text
		_modal.title = text
		_modal.set_accent(game_content.runes.ui.accent_color)


func _on_load_state_changed(_new_state: int) -> void:
	_show_text()
