class_name DebugBalancingPanel
extends VBoxContainer
## Die Knöpfe, die die Balancing-Vorschau (PRD_Dungeon_Skalierung 14.5) und die Balancing-Leiter
## (PRD Balancing-Leiter 10) öffnen, neben dem Debug-Item-Geber. Nur im Debug-Build (Regel 10): In
## einem Release-Build entfernt sich das Panel beim Start selbst. Ein Fenster entsteht beim ersten
## Klick; der Knopf der Leiter entsteht im Code (ein Dev-Werkzeug, keine Spielszene).

## Öffnet die Vorschau.
@export var open_button: Button
## Die Texte der Oberfläche des Dungeons (die Wörter der Bewertung).
@export var dungeon_ui_config: DungeonUiConfig

var _window: DebugBalancingWindow = null
var _ladder_window: DebugLadderWindow = null


func _ready() -> void:
	if not DebugBalancingWindow.is_available():
		queue_free()
		return
	open_button.text = GameState.game_content.dungeon.balancing_ui.window_title
	open_button.pressed.connect(_open_window)
	var ladder_button := Button.new()
	ladder_button.name = "LadderButton"
	ladder_button.text = GameState.game_content.dungeon.balancing_ui.ladder_window_title
	ladder_button.theme_type_variation = open_button.theme_type_variation
	ladder_button.pressed.connect(_open_ladder_window)
	add_child(ladder_button)


func _open_window() -> void:
	if _window == null:
		_window = DebugBalancingWindow.new()
		add_child(_window)
		_window.setup(GameState.game_content.dungeon, dungeon_ui_config)
		_window.size = get_viewport().get_visible_rect().size * 0.8
	_window.popup_centered()


func _open_ladder_window() -> void:
	if _ladder_window == null:
		_ladder_window = DebugLadderWindow.new()
		add_child(_ladder_window)
		_ladder_window.setup(GameState.game_content, dungeon_ui_config)
		_ladder_window.size = get_viewport().get_visible_rect().size * 0.8
	else:
		_ladder_window.refresh()
	_ladder_window.popup_centered()
