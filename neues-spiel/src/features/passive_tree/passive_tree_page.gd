class_name PassiveTreePage
extends VBoxContainer
## Der Eintrag „Passivbaum“ der Navigation (Wunsch von Daniel vom 15.11.2026): oben Level, EP
## bis zum nächsten Level und freie Punkte, darunter der Baum (`PassiveTreeView`) und die
## Bedienung. Liest nur den `GameState`; Vergeben und Zurücknehmen gehen über
## `allocate_passive_node` und `refund_passive_node`, sofort und ohne Rückfrage. Ein Fehlschlag
## steht als Meldung über dem Baum. `refresh()` bei jedem Signal, das Level oder Baum ändert. Im
## Debug-Build schreibt ein Dev-Knopf Kills gut (zum Testen der Level-ups). Seit 15.11.2026 füllt
## die Seite das ganze Fenster (`PassiveTreeScreen`); der Knopf „Zurück“ oben links bittet um das
## Schließen.

## Der Spieler will den Baum verlassen (Knopf „Zurück“).
signal back_requested

@export var ui_config: PassiveTreeUiConfig

## Ist das ein Debug-Build? Nur dann gibt es den Dev-Knopf. Ein Test setzt es vor dem Einhängen.
var is_debug_build: bool = OS.is_debug_build()

var _message: String = ""

@onready var _back_button: Button = %PassiveBackButton
@onready var _title_label: Label = %PassiveTitleLabel
@onready var _level_label: Label = %PassiveLevelLabel
@onready var _xp_bar: ProgressBar = %PassiveXpBar
@onready var _points_label: Label = %PassivePointsLabel
@onready var _message_label: Label = %PassiveMessageLabel
@onready var _not_loaded_label: Label = %PassiveNotLoadedLabel
@onready var _hint_label: Label = %PassiveHintLabel
@onready var _view: PassiveTreeView = %PassiveTreeView


func _ready() -> void:
	_back_button.text = ui_config.back_button_text
	_back_button.pressed.connect(back_requested.emit)
	_title_label.text = ui_config.title_text
	_hint_label.text = ui_config.hint_text
	_not_loaded_label.text = ui_config.not_loaded_text
	_view.ui_config = ui_config
	_view.allocate_requested.connect(_on_allocate_requested)
	_view.refund_requested.connect(_on_refund_requested)
	_add_dev_button()
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	GameState.meta_progression_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt alles neu.
func refresh() -> void:
	var has_game := GameState.has_game()
	_not_loaded_label.visible = not has_game
	_view.visible = has_game
	if not has_game:
		return
	var level := GameState.get_character_level()
	if level.is_max_level():
		_level_label.text = ui_config.max_level_format.format({"level": level.level})
		_xp_bar.value = _xp_bar.max_value
	else:
		_level_label.text = ui_config.level_format.format(
			{"level": level.level, "xp": level.xp_into_level, "needed": level.xp_for_next}
		)
		_xp_bar.max_value = level.xp_for_next
		_xp_bar.value = level.xp_into_level
	var free_points := GameState.get_available_passive_points()
	_points_label.text = ui_config.points_format.format(
		{"free": free_points, "total": level.total_points}
	)
	_message_label.text = _message
	_message_label.visible = not _message.is_empty()
	_view.show_tree(
		GameState.get_passive_tree(), GameState.get_allocated_passive_nodes(), free_points
	)


func get_view() -> PassiveTreeView:
	return _view


## Der Dev-Knopf in der Kopfzeile (nur im Debug-Build).
func _add_dev_button() -> void:
	if not is_debug_build:
		return
	var dev_button := Button.new()
	dev_button.name = "DevAddKillsButton"
	dev_button.theme_type_variation = &"SecondaryButton"
	dev_button.text = ui_config.dev_add_kills_format.format({"kills": ui_config.dev_kill_step})
	dev_button.pressed.connect(
		func() -> void: _show_outcome(GameState.debug_add_total_kills(ui_config.dev_kill_step))
	)
	(%PassiveTitleLabel as Label).get_parent().add_child(dev_button)


func _on_allocate_requested(node_id: String) -> void:
	_show_outcome(GameState.allocate_passive_node(node_id))


func _on_refund_requested(node_id: String) -> void:
	_show_outcome(GameState.refund_passive_node(node_id))


func _show_outcome(outcome: Outcome) -> void:
	_message = "" if outcome.is_ok else outcome.message
	refresh()
