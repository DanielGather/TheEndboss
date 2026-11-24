class_name BagWindowContent
extends VBoxContainer
## Der Inhalt des Fensters einer Tasche (PRD Inventar 3.4): das Innenraster mit grauer Überschrift
## und der Zeile "Belegt X / Y Felder" darunter. Das Raster ist ein `ItemGridBoard` für den
## Container dieser Tasche (`bag_instance_id`), es nimmt Items an und gibt sie her wie das Lager.
## Verschwindet die Tasche (zerstört), meldet der Inhalt `bag_gone`, damit das Fenster zugeht.
##
## Wer ihn einhängt, ruft erst `setup` auf (vor dem Einhängen in den Baum) und verbindet die
## Signale des Rasters (`get_board`).

## Die Tasche gibt es nicht mehr im Lager.
signal bag_gone(bag_instance_id: String)

## Texte und Maße.
@export var ui_config: InventoryGridUiConfig

## Die Instanz-ID der Tasche, deren Inneres gezeigt wird (oder der Name eines Stationsfachs).
var bag_instance_id: String = ""

var _caption_text: String = ""

@onready var _caption: Label = %Caption
@onready var _occupancy_label: Label = %OccupancyLabel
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
	var essence_config := GameState.game_content.essence_config
	if essence_config != null:
		_merge_all_button.text = essence_config.merge_all_button_text
		_merge_all_button.tooltip_text = essence_config.merge_all_tooltip
	_merge_all_button.pressed.connect(_on_merge_all_pressed)
	_collect_button.pressed.connect(_on_collect_pressed)
	GameState.grid_changed.connect(_update)
	GameState.load_state_changed.connect(_update.unbind(1))
	_update()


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
	_merge_all_button.visible = GameState.is_essence_merge_bag(bag_instance_id)
	_update_collect_button()


## Der Knopf "Alles einsammeln" steht nur bei Taschen, die etwas einsammeln.
func _update_collect_button() -> void:
	var bag_def := BagCollect.find_collecting_bag_def(
		GameState.save_data.holdings, bag_instance_id, GameState.game_content
	)
	_collect_button.visible = bag_def != null
	if bag_def == null:
		return
	_collect_button.text = bag_def.collect_button_text
	_collect_button.tooltip_text = bag_def.collect_tooltip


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
