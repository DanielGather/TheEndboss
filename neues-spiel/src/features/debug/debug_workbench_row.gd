class_name DebugWorkbenchRow
extends HFlowContainer
## Die Zeile „Werkbank“ im Debug-Item-Geber (Item-Umbau Teil 2, Etappe 7, PRD Item-Umschmieden 8):
## „Werkbank kostenlos“ lässt alle Schritte der Werkbank ohne Abbuchen laufen
## (`GameState.debug_free_reforge`), die Auswahl „Verderben“ erzwingt den Ausgang jedes Verderbens
## von Ausrüstung (`GameState.debug_forced_item_corruption`). Ressourcen gibt der Geber selbst (je
## Material ein Knopf). Beides gilt bis zum Neustart und wird nicht gespeichert. Nur im Debug-Build:
## Der Geber, der die Zeile anlegt, entfernt sich sonst selbst.

## Eintrag „gewürfelt“ der Auswahl (kein erzwungener Ausgang).
const ROLLED_TEXT: String = "gewürfelt"

var _free_check := CheckBox.new()
var _outcome_option := OptionButton.new()


func _ready() -> void:
	_free_check.text = "Werkbank kostenlos"
	_free_check.button_pressed = GameState.debug_free_reforge
	_free_check.toggled.connect(set_free)
	add_child(_free_check)
	var caption := Label.new()
	caption.text = "Verderben:"
	add_child(caption)
	# Die ID ist der Ausgang plus 1, weil -1 bei `add_item` „Index als ID“ heißt; 0 = gewürfelt.
	_outcome_option.add_item(ROLLED_TEXT, 0)
	var corruption := GameState.game_content.reforge_config.corruption
	for result: ItemCorruption.Result in ItemCorruption.Result.values():
		_outcome_option.add_item(corruption.get_outcome_name(result), result + 1)
	_outcome_option.select(
		_outcome_option.get_item_index(GameState.debug_forced_item_corruption + 1)
	)
	_outcome_option.item_selected.connect(
		func(index: int) -> void: force_outcome(_outcome_option.get_item_id(index) - 1)
	)
	add_child(_outcome_option)


## Schaltet „Werkbank kostenlos“ (auch für Tests).
func set_free(is_free: bool) -> void:
	_free_check.set_pressed_no_signal(is_free)
	GameState.debug_free_reforge = is_free


## Erzwingt diesen Ausgang (`ItemCorruption.Result`) oder -1 für gewürfelt (auch für Tests).
func force_outcome(result: int) -> void:
	_outcome_option.select(_outcome_option.get_item_index(result + 1))
	GameState.debug_forced_item_corruption = result
