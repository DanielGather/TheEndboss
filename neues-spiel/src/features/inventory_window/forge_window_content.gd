class_name ForgeWindowContent
extends StationWindowContent
## Der Inhalt des Fensters einer Schmiede (PRD Inventar 5.3). Seit dem Item-Umbau (PRD Item-Affixe
## 5, 06.12.2026) wird hier nichts mehr hergestellt: Ausrüstung fällt im Dungeon. Oben steht die
## Werkbank zum Umschmieden (`WorkbenchPanel`, PRD Item-Umschmieden 7); ein Stück, das im Raster
## per Rechtsklick gewählt wird, kommt hinein. Darunter die Fächer (Barren, Fertig), eine Infozeile
## und die Knöpfe "Barren einfüllen" und "Fertiges → Lager". Die Knöpfe rufen die Aktionen des
## `GameState`; Fehler und Ergebnisse kommen als Kurzmeldung.

## Texte der Knöpfe, Zeilen und Meldungen.
@export var ui_config: ForgeUiConfig

@onready var _info_label: Label = %InfoLabel
@onready var _fill_button: Button = %FillButton
@onready var _empty_button: Button = %EmptyButton
@onready var _workbench: WorkbenchPanel = %Workbench


func _ready() -> void:
	_fill_button.text = ui_config.fill_button_text
	_empty_button.text = ui_config.empty_button_text
	_fill_button.pressed.connect(_on_fill_pressed)
	_empty_button.pressed.connect(_on_empty_pressed)
	_connect_refresh()
	_refresh()


## Legt das Stück in die Werkbank, wenn es dort hineinpasst.
func take_selected_piece(instance_id: String) -> void:
	_workbench.select_piece(instance_id)


func _refresh() -> void:
	if not GameState.has_game():
		return
	var station_def := _find_station_def()
	if station_def == null:
		station_gone.emit(station_instance_id)
		return
	var holdings := GameState.save_data.holdings
	var input_container_id := _get_container_id(station_def, StationCompartmentDef.Role.INPUT)
	var output_container_id := _get_container_id(station_def, StationCompartmentDef.Role.OUTPUT)
	var ingot_count := _count_items(holdings.get_container_entries(input_container_id))
	_info_label.text = ui_config.stock_format.format({"ingots": ingot_count})
	if ingot_count == 0:
		_info_label.text = ui_config.empty_hint_text
	_empty_button.disabled = holdings.get_container_entries(output_container_id).is_empty()
	_empty_button.tooltip_text = ui_config.output_empty_text if _empty_button.disabled else ""


func _on_fill_pressed() -> void:
	var outcome := GameState.fill_forge_with_ingots(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.filled_format % (outcome as BulkTransferPlan).moved_count)


func _on_empty_pressed() -> void:
	var outcome := GameState.empty_forge_output(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.emptied_format % (outcome as BulkTransferPlan).moved_count)


func _report_failure(outcome: Outcome) -> void:
	AudioService.play(SoundEvent.Id.UI_DENY)
	toast_requested.emit(outcome.message)
