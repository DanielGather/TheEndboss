class_name CharacterLevelPanel
extends TitledPanel
## Das Charakter-Level im Charakter-Fenster (Wunsch von Daniel vom 15.11.2026) als Level-Karte (PRD
## UI-Überarbeitung 5.4): Level und EP groß, freie Punkte des Passivbaums daneben, der EP-Balken
## über die ganze Breite. Die freien Punkte sagen, wofür sie sind, und der Knopf "Passivbaum ›"
## bittet mit `passive_tree_requested` darum, ihn zu öffnen (PRD GUI-Untermenüs P1); der Knopf
## "Charakter-Level zurücksetzen" steht seitdem im Abschnitt "Zurücksetzen" der Seite. Liest nur den
## `GameState`; `refresh()` beim Laden und bei jeder Änderung von Kills oder Knoten
## (`meta_progression_changed`). Ohne Spiel unsichtbar.

## Der Spieler will den Passivbaum öffnen, um seine freien Punkte zu vergeben.
signal passive_tree_requested

## Texte (dieselben wie auf der Seite des Passivbaums).
@export var ui_config: PassiveTreeUiConfig

@onready var _level_label: Label = %CharacterLevelLabel
@onready var _xp_bar: ProgressBar = %CharacterXpBar
@onready var _points_label: Label = %CharacterPointsLabel
@onready var _passive_tree_button: Button = %PassiveTreeButton


func _ready() -> void:
	super._ready()
	title = ui_config.character_title_text
	_passive_tree_button.text = ui_config.open_passive_tree_text
	_passive_tree_button.pressed.connect(passive_tree_requested.emit)
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	GameState.meta_progression_changed.connect(refresh)
	refresh()


## Liest Level und Punkte aus dem `GameState` und zeigt sie.
func refresh() -> void:
	visible = GameState.has_game()
	if not visible:
		return
	var level := GameState.get_character_level()
	if level.is_max_level():
		_level_label.text = ui_config.max_level_format.format({"level": level.level})
		_xp_bar.max_value = 1.0
		_xp_bar.value = 1.0
	else:
		_level_label.text = ui_config.level_format.format(
			{"level": level.level, "xp": level.xp_into_level, "needed": level.xp_for_next}
		)
		_xp_bar.max_value = level.xp_for_next
		_xp_bar.value = level.xp_into_level
	_points_label.text = ui_config.character_points_format.format(
		{"free": GameState.get_available_passive_points(), "total": level.total_points}
	)
