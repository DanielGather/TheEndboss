class_name DungeonStartScreen
extends Control
## Der Start-Bildschirm des Dungeons (DungeonStartScreen.tsx in TheIdle): ein Rahmen "Dungeon" über
## der abgedunkelten, noch stillen Welt mit der Einleitung, der Fähigkeit, mit der der Lauf beginnt
## (immer der Feuerball, PRD 7.2: nur Anzeige, keine Auswahl), und dem Knopf "Dungeon betreten".
## Neu ist "Zurück" (die Referenz zeigt den Bildschirm als Seite der Navigation).
##
## Die Einleitung nennt die Tasten aus der InputMap (`InputActionText`, Regel 3): Bewegen (WASD) und
## Pause (Esc); dass der Feuerball im Dungeon von selbst zielt, steht im Text. Ein Baustein: Er
## meldet die Wünsche, die Welt beginnt den Lauf oder schließt.

## Der Spieler will den Lauf beginnen.
signal enter_requested
## Der Spieler will zurück zur Hauptszene.
signal back_requested

## Überschrift, Einleitung und Knöpfe.
@export var ui_config: DungeonUiConfig

@onready var _panel: TitledPanel = %Panel
@onready var _intro_label: Label = %IntroLabel
@onready var _ability_heading_label: Label = %AbilityHeadingLabel
@onready var _ability_name_label: Label = %AbilityNameLabel
@onready var _ability_description_label: Label = %AbilityDescriptionLabel
@onready var _enter_button: Button = %EnterButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_panel.title = ui_config.start_title
	_intro_label.text = build_intro_text()
	_ability_heading_label.text = ui_config.start_ability_heading
	_enter_button.text = ui_config.enter_button
	_back_button.text = ui_config.start_back_button
	_enter_button.pressed.connect(enter_requested.emit)
	_back_button.pressed.connect(back_requested.emit)


## Die Einleitung mit den Tasten zum Bewegen und zur Pause aus der InputMap.
func build_intro_text() -> String:
	var move_actions: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]
	var keys: Dictionary[String, String] = {
		"move": InputActionText.get_keys_text(move_actions),
		"pause": InputActionText.get_key_text(&"ui_cancel"),
	}
	return ui_config.start_intro_format.format(keys)


## Die Fähigkeit, mit der der Lauf beginnt (Name und Beschreibung aus ihrer Config).
func show_ability(ability: AbilityDef) -> void:
	_ability_name_label.text = ability.display_name
	_ability_description_label.text = ability.description


## Zeigt den Bildschirm; der Fokus liegt auf "Dungeon betreten", damit Enter den Lauf beginnt.
func open() -> void:
	visible = true
	_enter_button.grab_focus()


func close() -> void:
	visible = false
