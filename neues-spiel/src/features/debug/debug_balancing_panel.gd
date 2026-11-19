class_name DebugBalancingPanel
extends VBoxContainer
## Die Knöpfe, die die Balancing-Vorschau (PRD_Dungeon_Skalierung 14.5), die Balancing-Leiter
## (PRD Balancing-Leiter 10) und die Balancing-Simulation (PRD Balancing-Simulation 3) öffnen,
## neben dem Debug-Item-Geber. Nur im Debug-Build (Regel 10): In einem Release-Build entfernt sich
## das Panel beim Start selbst. Ein Fenster entsteht beim ersten Klick; die Knöpfe von Leiter und
## Simulation entstehen im Code (Dev-Werkzeuge, keine Spielszene).

## Öffnet die Vorschau.
@export var open_button: Button
## Die Texte der Oberfläche des Dungeons (die Wörter der Bewertung).
@export var dungeon_ui_config: DungeonUiConfig
## Texte, Formate und Farbstufen der Balancing-Simulation.
@export var simulation_ui_config: SimulationUiConfig

var _window: DebugBalancingWindow = null
var _ladder_window: DebugLadderWindow = null
var _simulation_window: DebugSimulationWindow = null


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
	var simulation_button := Button.new()
	simulation_button.name = "SimulationButton"
	simulation_button.text = simulation_ui_config.window_title
	simulation_button.theme_type_variation = open_button.theme_type_variation
	simulation_button.pressed.connect(_open_simulation_window)
	add_child(simulation_button)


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


## Die Ergebnisse der Simulation bleiben beim erneuten Öffnen stehen (sie kosten Rechenzeit).
func _open_simulation_window() -> void:
	if _simulation_window == null:
		_simulation_window = DebugSimulationWindow.new()
		add_child(_simulation_window)
		_simulation_window.setup(GameState.game_content, simulation_ui_config, dungeon_ui_config)
		_simulation_window.size = get_viewport().get_visible_rect().size * 0.8
	_simulation_window.popup_centered()
