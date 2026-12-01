class_name SmelterWindowContent
extends StationWindowContent
## Der Inhalt des Fensters eines Schmelzofens (PRD Inventar 5.2): oben die Infozeile ("Im Ofen: 57
## Erz, 2 Kohle → ergibt 6 Barren") und die graue Regelzeile, darunter die Fächer nebeneinander
## (Eingabe, Zusatz, Ausgabe, je ein `BagWindowContent` mit eigenem Raster) und unten die vier
## Knöpfe. Das Fenster ändert nichts selbst: Die Knöpfe rufen die Aktionen des `GameState` und
## melden das Ergebnis als Kurzmeldung (`toast_requested`). Es liest den Stand bei jedem Signal neu.
##
## Wer es einhängt, ruft erst `setup` auf (vor dem Einhängen in den Baum) und verbindet die Signale
## der Raster (`get_boards`).
##
## PRD GUI-Untermenüs P4 (gemeinsamer Stationsrahmen): oben Berufszeile und Enzyklopädie-Knopf, ein
## leerer Ofen nennt den nächsten Schritt, unten links die Nebenaktionen und rechts die einzige
## Hauptaktion "Alles schmelzen · N Barren". Gesperrte Knöpfe nennen ihren Grund (im Text der
## Hauptaktion, sonst im Tooltip); beim Öffnen liegt der Fokus auf dem sinnvollen nächsten Knopf.

## Texte der Knöpfe, Zeilen und Meldungen.
@export var ui_config: SmelterUiConfig

@onready var _info_label: Label = %InfoLabel
@onready var _rule_label: Label = %RuleLabel
@onready var _fill_button: Button = %FillButton
@onready var _smelt_one_button: Button = %SmeltOneButton
@onready var _smelt_all_button: Button = %SmeltAllButton
@onready var _empty_button: Button = %EmptyButton


func _ready() -> void:
	_fill_button.text = ui_config.fill_button_text
	_smelt_one_button.text = ui_config.smelt_one_button_text
	_empty_button.text = ui_config.empty_button_text
	_fill_button.pressed.connect(_on_fill_pressed)
	_smelt_one_button.pressed.connect(_on_smelt_pressed.bind(1))
	_smelt_all_button.pressed.connect(_on_smelt_pressed.bind(GameState.PREVIEW_INGOT_LIMIT))
	_empty_button.pressed.connect(_on_empty_pressed)
	_connect_refresh()
	_refresh()
	_focus_next_step.call_deferred()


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
	var ore_count := _count_items(holdings.get_container_entries(input_id))
	_info_label.text = ui_config.info_format.format(
		{
			"ore": ore_count,
			"coal": _count_items(holdings.get_container_entries(additive_id)),
			"ingots": ingots_possible
		}
	)
	if ore_count == 0:
		_info_label.text = ui_config.empty_hint_text
	_rule_label.text = _build_rule_text()
	var blocked_reason := "" if preview.is_ok else _describe_block(preview)
	_smelt_one_button.disabled = not preview.is_ok
	_smelt_one_button.tooltip_text = blocked_reason
	_smelt_all_button.disabled = not preview.is_ok
	_smelt_all_button.text = ui_config.smelt_all_format.format({"ingots": ingots_possible})
	if not preview.is_ok:
		_smelt_all_button.text = blocked_reason
	_empty_button.disabled = holdings.get_container_entries(output_id).is_empty()
	_empty_button.tooltip_text = ui_config.output_empty_text if _empty_button.disabled else ""


## Warum nicht geschmolzen werden kann, kurz genug für den Knopf.
func _describe_block(preview: Outcome) -> String:
	if preview.code == ErrorCodes.SMELTER_OUTPUT_FULL:
		return ui_config.output_full_text
	return preview.message.trim_suffix(".")


## Beim Öffnen: die Hauptaktion, wenn sie geht, sonst das Einfüllen.
func _focus_next_step() -> void:
	if not is_inside_tree():
		return
	if _smelt_all_button.disabled:
		_fill_button.grab_focus()
		return
	_smelt_all_button.grab_focus()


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
