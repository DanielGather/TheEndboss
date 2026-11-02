class_name DebugBalancingPanel
extends VBoxContainer
## Der Knopf, der die Balancing-Vorschau öffnet (PRD_Dungeon_Skalierung 14.5), neben dem
## Debug-Item-Geber. Nur im Debug-Build (Regel 10): In einem Release-Build entfernt er sich beim
## Start selbst. Das Fenster entsteht beim ersten Klick.

## Öffnet die Vorschau.
@export var open_button: Button
## Die Texte der Oberfläche des Dungeons (die Wörter der Bewertung).
@export var dungeon_ui_config: DungeonUiConfig

var _window: DebugBalancingWindow = null


func _ready() -> void:
	if not DebugBalancingWindow.is_available():
		queue_free()
		return
	open_button.text = GameState.game_content.dungeon.balancing_ui.window_title
	open_button.pressed.connect(_open_window)


func _open_window() -> void:
	if _window == null:
		_window = DebugBalancingWindow.new()
		add_child(_window)
		_window.setup(GameState.game_content.dungeon, dungeon_ui_config)
		_window.size = get_viewport().get_visible_rect().size * 0.8
	_window.popup_centered()
