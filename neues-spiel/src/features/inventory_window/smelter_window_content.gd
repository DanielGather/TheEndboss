class_name SmelterWindowContent
extends VBoxContainer
## Der Inhalt des Fensters eines Schmelzofens (PRD Inventar 5.2): oben die Infozeile ("Im Ofen: 57
## Erz, 2 Kohle → ergibt 6 Barren") und die graue Regelzeile, darunter die Fächer nebeneinander
## (Eingabe, Zusatz, Ausgabe, je ein `BagWindowContent` mit eigenem Raster) und unten die vier
## Knöpfe. Das Fenster ändert nichts selbst: Die Knöpfe rufen die Aktionen des `GameState` und
## melden das Ergebnis als Kurzmeldung (`toast_requested`). Es liest den Stand bei jedem Signal neu.
##
## Wer es einhängt, ruft erst `setup` auf (vor dem Einhängen in den Baum) und verbindet die Signale
## der Raster (`get_boards`).

## Eine Kurzmeldung soll erscheinen.
signal toast_requested(message: String)
## Den Ofen gibt es nicht mehr im Lager; das Fenster soll zugehen.
signal station_gone(station_instance_id: String)

## Texte der Knöpfe, Zeilen und Meldungen.
@export var ui_config: SmelterUiConfig
## Das Fach: der Inhalt eines Taschen-Fensters (`BagWindowContent`), hier mit eigener Überschrift.
@export var compartment_scene: PackedScene

## Die Instanz-ID des Ofens, dessen Inhalt gezeigt wird.
var station_instance_id: String = ""

var _compartment_contents: Array[BagWindowContent] = []

@onready var _info_label: Label = %InfoLabel
@onready var _rule_label: Label = %RuleLabel
@onready var _fill_button: Button = %FillButton
@onready var _smelt_one_button: Button = %SmeltOneButton
@onready var _smelt_all_button: Button = %SmeltAllButton
@onready var _empty_button: Button = %EmptyButton


## Legt fest, welcher Ofen gezeigt wird, und baut seine Fächer. Vor dem Einhängen in den Baum
## aufrufen.
func setup(new_station_instance_id: String) -> void:
	station_instance_id = new_station_instance_id
	var station_def := _find_station_def()
	if station_def == null:
		return
	var compartments_row := get_node("%CompartmentsRow") as HBoxContainer
	for compartment in station_def.compartments:
		var compartment_content := compartment_scene.instantiate() as BagWindowContent
		compartment_content.setup(
			ContainerIds.of_compartment(station_instance_id, compartment.id), compartment.caption
		)
		compartment_content.bag_gone.connect(_on_compartment_gone)
		compartments_row.add_child(compartment_content)
		_compartment_contents.append(compartment_content)


func _ready() -> void:
	_fill_button.text = ui_config.fill_button_text
	_smelt_one_button.text = ui_config.smelt_one_button_text
	_smelt_all_button.text = ui_config.smelt_all_button_text
	_empty_button.text = ui_config.empty_button_text
	_fill_button.pressed.connect(_on_fill_pressed)
	_smelt_one_button.pressed.connect(_on_smelt_pressed.bind(1))
	_smelt_all_button.pressed.connect(_on_smelt_pressed.bind(GameState.PREVIEW_INGOT_LIMIT))
	_empty_button.pressed.connect(_on_empty_pressed)
	GameState.grid_changed.connect(_refresh)
	GameState.skill_changed.connect(_refresh.unbind(1))
	GameState.load_state_changed.connect(_refresh.unbind(1))
	_refresh()


## Die Raster der Fächer (auch vor dem Einhängen in den Baum).
func get_boards() -> Array[ItemGridBoard]:
	var boards: Array[ItemGridBoard] = []
	for compartment_content in _compartment_contents:
		boards.append(compartment_content.get_board())
	return boards


func _find_station_def() -> StationItemDef:
	if not GameState.has_game():
		return null
	var station_entry := GameState.save_data.holdings.find_entry(station_instance_id)
	if station_entry == null:
		return null
	return GameState.game_content.get_item(station_entry.item_id) as StationItemDef


func _refresh() -> void:
	if not GameState.has_game():
		return
	if _find_station_def() == null:
		station_gone.emit(station_instance_id)
		return

	var holdings := GameState.save_data.holdings
	var station_def := _find_station_def()
	var input_id := _get_container_id(station_def, StationCompartmentDef.Role.INPUT)
	var additive_id := _get_container_id(station_def, StationCompartmentDef.Role.ADDITIVE)
	var output_id := _get_container_id(station_def, StationCompartmentDef.Role.OUTPUT)

	var preview := GameState.preview_smelter(station_instance_id)
	var ingots_possible := (preview as SmeltResult).ingots_made if preview.is_ok else 0
	_info_label.text = ui_config.info_format.format(
		{
			"ore": _count_items(holdings.get_container_entries(input_id)),
			"coal": _count_items(holdings.get_container_entries(additive_id)),
			"ingots": ingots_possible
		}
	)
	_rule_label.text = _build_rule_text()
	_smelt_one_button.disabled = not preview.is_ok
	_smelt_all_button.disabled = not preview.is_ok
	_empty_button.disabled = holdings.get_container_entries(output_id).is_empty()


## Die Regelzeile mit den Zahlen des ersten Schmelz-Rezepts und der Glutkohle.
func _build_rule_text() -> String:
	var game_content := GameState.game_content
	var ore_per_ingot := 0
	if not game_content.smelting_recipes.is_empty():
		var first_recipe := game_content.smelting_recipes[0]
		if not first_recipe.inputs.is_empty():
			ore_per_ingot = first_recipe.inputs[0].quantity
	var smelter_config := game_content.smelter_config
	return ui_config.rule_format.format(
		{
			"ore": ore_per_ingot,
			"coal_ore": maxi(1, ore_per_ingot - smelter_config.coal_ore_saving),
			"coal": smelter_config.coal_per_ingot
		}
	)


func _get_container_id(station_def: StationItemDef, role: StationCompartmentDef.Role) -> String:
	var compartment := station_def.get_compartment_by_role(role)
	return ContainerIds.of_compartment(station_instance_id, compartment.id)


func _count_items(entries: Array[GridItemEntry]) -> int:
	var total := 0
	for container_entry in entries:
		total += container_entry.count
	return total


func _on_fill_pressed() -> void:
	var outcome := GameState.fill_smelter_with_ore(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.filled_format % (outcome as BulkTransferPlan).moved_count)


func _on_smelt_pressed(max_ingots: int) -> void:
	var outcome := GameState.smelt_in_smelter(station_instance_id, max_ingots)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.CRAFT_DONE)
	var smelt_result := outcome as SmeltResult
	var message := ui_config.smelted_format % smelt_result.ingots_made
	if smelt_result.stop_code == ErrorCodes.SMELTER_OUTPUT_FULL:
		message += " · " + ui_config.output_full_text
	toast_requested.emit(message)


func _on_empty_pressed() -> void:
	var outcome := GameState.empty_smelter_output(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.emptied_format % (outcome as BulkTransferPlan).moved_count)


func _report_failure(outcome: Outcome) -> void:
	AudioService.play(SoundEvent.Id.UI_DENY)
	if outcome.code == ErrorCodes.SMELTER_OUTPUT_FULL:
		toast_requested.emit(ui_config.output_full_text)
		return
	toast_requested.emit(outcome.message)


func _on_compartment_gone(_container_id: String) -> void:
	station_gone.emit(station_instance_id)
