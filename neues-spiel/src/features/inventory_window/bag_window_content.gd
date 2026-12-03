class_name BagWindowContent
extends VBoxContainer
## Der Inhalt des Fensters einer Tasche (PRD Inventar 3.4): das Innenraster mit grauer Überschrift
## und der Zeile "Belegt X / Y Felder" darunter. Das Raster ist ein `ItemGridBoard` für den
## Container dieser Tasche (`bag_instance_id`), es nimmt Items an und gibt sie her wie das Lager.
## Verschwindet die Tasche (zerstört), meldet der Inhalt `bag_gone`, damit das Fenster zugeht.
##
## Wer ihn einhängt, ruft erst `setup` auf (vor dem Einhängen in den Baum) und verbindet die
## Signale des Rasters (`get_board`).
##
## PRD GUI-Untermenüs P7 (Rahmen wie die Stationen, P4): Im Fenster einer echten Tasche steht oben
## rechts der Enzyklopädie-Knopf, darunter, was hineinpasst (die Beschreibung der Tasche); eine
## leere Tasche nennt den nächsten Schritt. Erzbeutel und Essenz-Tasche haben unten rechts ihre
## einzige Hauptaktion, gesperrt mit dem Grund im Text; beim Öffnen liegt der Fokus darauf, wenn
## sie geht. Die Fächer der Stationen (dieselbe Szene) zeigen davon nichts.

## Die Tasche gibt es nicht mehr im Lager.
signal bag_gone(bag_instance_id: String)

## Texte und Maße.
@export var ui_config: InventoryGridUiConfig

## Die Instanz-ID der Tasche, deren Inneres gezeigt wird (oder der Name eines Stationsfachs).
var bag_instance_id: String = ""

var _caption_text: String = ""

@onready var _head_row: Control = %HeadRow
@onready var _caption: Label = %Caption
@onready var _occupancy_label: Label = %OccupancyLabel
@onready var _empty_hint_label: Label = %EmptyHintLabel
@onready var _button_row: Control = %ButtonRow
@onready var _merge_all_button: Button = %MergeAllButton
@onready var _collect_button: Button = %CollectButton


## Legt fest, welche Tasche (oder welches Fach einer Station) gezeigt wird und, wenn nötig, eine
## eigene graue Überschrift (leer = die der Config). Vor dem Einhängen in den Baum aufrufen.
func setup(new_bag_instance_id: String, caption_text: String = "") -> void:
	bag_instance_id = new_bag_instance_id
	_caption_text = caption_text
	get_board().bag_instance_id = new_bag_instance_id


func _ready() -> void:
	_caption.text = ui_config.bag_window_caption if _caption_text.is_empty() else _caption_text
	var bag_def := _find_bag_def()
	_head_row.visible = bag_def != null
	if bag_def != null and _caption_text.is_empty() and not bag_def.description.is_empty():
		_caption.text = bag_def.description
		_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var essence_config := GameState.game_content.essence_config
	if essence_config != null:
		_merge_all_button.tooltip_text = essence_config.merge_all_tooltip
	_merge_all_button.pressed.connect(_on_merge_all_pressed)
	_collect_button.pressed.connect(_on_collect_pressed)
	GameState.grid_changed.connect(_update)
	GameState.load_state_changed.connect(_update.unbind(1))
	_update()
	_focus_main_action.call_deferred()


## Das Raster mit dem Inhalt der Tasche (auch vor dem Einhängen in den Baum).
func get_board() -> ItemGridBoard:
	return get_node("%Board") as ItemGridBoard


func _update() -> void:
	if not GameState.has_game():
		return
	var container_def := GameState.save_data.holdings.get_container_def(
		bag_instance_id, GameState.game_content
	)
	if container_def == null:
		bag_gone.emit(bag_instance_id)
		return
	var holdings := GameState.save_data.holdings
	var occupied_cells := InventoryGrid.count_occupied_cells(
		holdings.get_bag_entries(bag_instance_id),
		GameState.game_content.get_item_shapes_by_item_id()
	)
	_occupancy_label.text = (
		ui_config.occupancy_format % [occupied_cells, container_def.size.x * container_def.size.y]
	)
	_occupancy_label.visible = GameState.game_content.feature_flags.inventory_labels
	_update_merge_all_button()
	_update_collect_button()
	_button_row.visible = _merge_all_button.visible or _collect_button.visible
	_update_empty_hint(occupied_cells == 0)
	_fit_text_width()


## Die umbrechenden Zeilen (Beschreibung, Leerhinweis) bekommen die Breite des übrigen Inhalts,
## bevor das Fenster gemessen wird (Fehler 02.12.): Ohne Breite brechen sie nach jedem Wort um, und
## das Fenster wird bildschirmhoch und schrumpft danach nicht wieder.
func _fit_text_width() -> void:
	var width := get_board().get_combined_minimum_size().x
	for row: Control in [_head_row, _button_row]:
		if row.visible:
			width = maxf(width, row.get_combined_minimum_size().x)
	for line_label: Label in [_caption, _empty_hint_label]:
		if line_label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		line_label.custom_minimum_size.x = width
		line_label.size.x = width
		line_label.update_minimum_size()


## Der Knopf "Alles zusammenführen" steht nur in der Essenz-Tasche; gesperrt nennt er den Grund.
func _update_merge_all_button() -> void:
	_merge_all_button.visible = GameState.is_essence_merge_bag(bag_instance_id)
	if not _merge_all_button.visible:
		return
	var preview := EssenceMerge.plan_merge_all(
		GameState.save_data.holdings, bag_instance_id, GameState.game_content
	)
	_merge_all_button.disabled = not preview.is_ok
	_merge_all_button.text = GameState.game_content.essence_config.merge_all_button_text
	if preview.code == ErrorCodes.ESSENCE_MERGE_NOTHING:
		_merge_all_button.text = ui_config.merge_nothing_text
	elif not preview.is_ok:
		_merge_all_button.text = _describe_block(preview)


## Der Knopf "Alles einsammeln" steht nur bei Taschen, die etwas einsammeln; er nennt die Menge,
## gesperrt den Grund.
func _update_collect_button() -> void:
	var bag_def := BagCollect.find_collecting_bag_def(
		GameState.save_data.holdings, bag_instance_id, GameState.game_content
	)
	_collect_button.visible = bag_def != null
	if bag_def == null:
		return
	_collect_button.tooltip_text = bag_def.collect_tooltip
	var preview := BagCollect.plan_collect(
		GameState.save_data.holdings, bag_instance_id, GameState.game_content
	)
	_collect_button.disabled = not preview.is_ok
	if preview.code == ErrorCodes.BAG_COLLECT_NOTHING:
		_collect_button.text = ui_config.collect_nothing_text
		return
	if not preview.is_ok:
		_collect_button.text = _describe_block(preview)
		return
	_collect_button.text = (
		ui_config
		. collect_count_format
		. format(
			{
				"action": bag_def.collect_button_text,
				"count": (preview as BulkTransferPlan).moved_count,
			}
		)
	)


## Warum die Hauptaktion nicht geht, kurz genug für den Knopf.
func _describe_block(preview: Outcome) -> String:
	if preview.code == ErrorCodes.GRID_NO_SPACE:
		return ui_config.bag_full_text
	return preview.message.trim_suffix(".")


## Eine leere Tasche nennt den nächsten Schritt: Einsammeln, wenn es geht, sonst Hineinziehen.
func _update_empty_hint(is_empty: bool) -> void:
	_empty_hint_label.visible = is_empty and _head_row.visible
	if not _empty_hint_label.visible:
		return
	_empty_hint_label.text = ui_config.bag_empty_hint_text
	if _collect_button.visible and not _collect_button.disabled:
		var bag_def := _find_bag_def()
		_empty_hint_label.text = ui_config.bag_empty_collect_format % bag_def.collect_button_text


## Beim Öffnen: die Hauptaktion, wenn es eine gibt und sie geht.
func _focus_main_action() -> void:
	if not is_inside_tree():
		return
	for main_action in [_collect_button, _merge_all_button] as Array[Button]:
		if main_action.visible and not main_action.disabled:
			main_action.grab_focus()
			return


## Die Tasche, deren Inneres gezeigt wird; null beim Fach einer Station.
func _find_bag_def() -> BagItemDef:
	if not GameState.has_game():
		return null
	var bag_entry := GameState.save_data.holdings.find_entry(bag_instance_id)
	if bag_entry == null:
		return null
	return GameState.game_content.get_item(bag_entry.item_id) as BagItemDef


func _on_collect_pressed() -> void:
	var outcome := GameState.collect_into_bag(bag_instance_id)
	if not outcome.is_ok:
		AudioService.play(SoundEvent.Id.UI_DENY)
		get_board().move_rejected.emit(outcome.message)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	var plan := outcome as BulkTransferPlan
	if plan.leftover_count > 0:
		get_board().toast_requested.emit(ui_config.toast_partial_text)
		return
	get_board().toast_requested.emit(ui_config.toast_collected_format % plan.moved_count)


## "Alles zusammenführen" in der Essenz-Tasche; das Raster meldet das Ergebnis.
func _on_merge_all_pressed() -> void:
	var outcome := GameState.merge_all_essences(bag_instance_id)
	if not outcome.is_ok:
		AudioService.play(SoundEvent.Id.UI_DENY)
		get_board().move_rejected.emit(outcome.message)
		return
	get_board().announce_essence_merge(outcome as EssenceMergePlan)
