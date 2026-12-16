class_name InventoryGrids
extends VBoxContainer
## Die beiden Raster, das Detail-Fenster und darunter Hinweis und Fehlermeldung
## (InventoryGrids.tsx in TheIdle). Die Referenz fängt dort die Zeigerereignisse selbst ab; hier
## übernehmen das Godots Drag & Drop (`ItemGridBoard`, `GridItemView`) und das Detail-Fenster
## (`ItemDetailPanel`). Diese Komposition hält nur, was dazwischen liegt:
## - Die Wahl per Rechtsklick (Beschluss 39) geht an beide Raster (Rahmen um das Item) und an das
##   Detail-Fenster. Sie folgt dem Item beim Verschieben ins andere Raster und fällt weg, wenn
##   das Item in keinem Raster mehr liegt.
## - Ein abgelehntes Verschieben erscheint als Meldung "Verschieben fehlgeschlagen: ..." (die
##   Meldung der Domain, `GRID_*`); das nächste Verschieben, das gelingt, nimmt sie weg.
## - Der Hinweis nennt die Taste zum Drehen aus der InputMap (Action `rotate_item`).
## Die Raster und das Fenster liegen in einer festen Zeile von links nach rechts: aktives Raster,
## Lager, Detail-Fenster. Anders als die Referenz (`flex-wrap`) bricht sie nicht um. Sie ist
## rund 1310 px breit (Zellen 44 px, aktives Raster 8 Spalten, Detail-Fenster 340 px) und
## passt neben die Seitenleiste, solange die Debug-Schublade der Hauptszene zu ist (F2). Titel und
## Texte stehen in der `InventoryGridUiConfig`.

## Schlüssel des Fensters "Einschmelzen" beim `InventoryWindowManager`.
const BULK_SALVAGE_WINDOW: StringName = &"bulk_salvage"

## Titel der Raster, Hinweis und Meldung.
@export var ui_config: InventoryGridUiConfig
## Der Inhalt des Fensters einer Tasche (`BagWindowContent`).
@export var bag_window_content_scene: PackedScene
## Der Inhalt des Fensters eines Schmelzofens (`SmelterWindowContent`).
@export var smelter_window_content_scene: PackedScene
## Der Inhalt des Fensters einer Schmiede (`ForgeWindowContent`).
@export var forge_window_content_scene: PackedScene
## Der Inhalt des Fensters einer Juwelier-Station (`JewelerWindowContent`).
@export var jeweler_window_content_scene: PackedScene
## Der Inhalt des Fensters "Einschmelzen" (`BulkSalvageContent`, PRD Einschmelzen 3.4).
@export var bulk_salvage_content_scene: PackedScene
## Texte des Einschmelzens (Knopf unter dem Lager, Titel des Fensters).
@export var salvage_ui_config: SalvageUiConfig

## Die per Rechtsklick gewählte Instanz (Zustand der Oberfläche; leer = nichts gewählt).
var _selected_instance_id: String = ""

@onready var _active_panel: InventoryWindow = %ActivePanel
@onready var _storage_panel: InventoryWindow = %StoragePanel
@onready var _active_caption: Label = %ActiveCaption
@onready var _storage_caption: Label = %StorageCaption
@onready var _active_board: ItemGridBoard = %ActiveBoard
@onready var _storage_board: ItemGridBoard = %StorageBoard
@onready var _active_occupancy_label: Label = %ActiveOccupancyLabel
@onready var _active_growth_label: Label = %ActiveGrowthLabel
@onready var _storage_occupancy_label: Label = %StorageOccupancyLabel
@onready var _detail_panel: ItemDetailPanel = %ItemDetailPanel
@onready var _window_manager: InventoryWindowManager = %WindowManager
@onready var _open_mode_button: Button = %OpenModeButton
@onready var _hint_label: Label = %HintLabel
@onready var _error_label: Label = %ErrorLabel
@onready var _bulk_salvage_button: Button = %BulkSalvageButton


func _ready() -> void:
	_setup_fixed_windows()
	_hint_label.text = ui_config.hint_format % InputActionText.get_key_text(&"rotate_item")
	if GameState.game_content != null and GameState.game_content.inventory_grid_config.allow_mirror:
		_hint_label.text += (
			ui_config.mirror_hint_format % InputActionText.get_key_text(&"mirror_item")
		)
	_error_label.visible = false
	var pending_relics := PendingRelicsRow.new()
	pending_relics.name = "PendingRelics"
	add_child(pending_relics)
	move_child(pending_relics, 1)
	var pending_gear := PendingGearRow.new()
	pending_gear.name = "PendingGear"
	add_child(pending_gear)
	move_child(pending_gear, 2)
	for board: ItemGridBoard in [_active_board, _storage_board]:
		_connect_board(board)
	_window_manager.windows_changed.connect(_update_open_bag_marks)
	GameState.dungeon_loot_lost.connect(_on_dungeon_loot_lost)
	GameState.grid_changed.connect(_on_grid_changed)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.boss_records_changed.connect(_update_growth_goal)
	_update_growth_goal()
	_update_occupancy()
	_open_mode_button.pressed.connect(_on_open_mode_pressed)
	_bulk_salvage_button.text = salvage_ui_config.bulk_open_button
	_bulk_salvage_button.pressed.connect(_on_bulk_salvage_pressed)
	_window_manager.mode_changed.connect(_update_open_mode_button.unbind(1))
	_update_open_mode_button()


## Aktives Raster und Lager sind feste Fenster (PRD Inventar 3.4): Kopfzeile mit Titel und grauem
## Zusatz, graue Zeile über dem Raster, kein ✕ und nicht verschiebbar.
func _setup_fixed_windows() -> void:
	if GameState.game_content == null:
		return
	_active_panel.set_header(ui_config.active_grid_title, ui_config.active_grid_subtitle)
	_update_storage_header()
	_active_caption.text = ui_config.active_grid_caption
	_storage_caption.text = ui_config.storage_grid_caption
	for fixed_window: InventoryWindow in [_active_panel, _storage_panel]:
		fixed_window.is_closable = false
		fixed_window.is_draggable = false


## Der graue Zusatz des Lagers nennt seine Größe samt Ausbau.
func _update_storage_header() -> void:
	var storage_size := GameState.game_content.inventory_grid_config.storage_grid_size
	if GameState.has_game():
		storage_size += GameState.save_data.holdings.growth.storage_gain
	_storage_panel.set_header(
		ui_config.storage_grid_title,
		ui_config.storage_grid_subtitle_format % [storage_size.x, storage_size.y]
	)


## Wählt das Item mit dieser Instanz-ID in beiden Rastern und im Detail-Fenster (leer = nichts).
func _select(instance_id: String) -> void:
	_selected_instance_id = instance_id
	for board in _get_all_boards():
		board.set_selected_instance_id(instance_id)
	_detail_panel.show_selection(instance_id)


## Liegt die Instanz in irgendeinem Container (Raster oder Tasche)?
func _is_in_a_grid(instance_id: String) -> bool:
	return GameState.has_game() and GameState.save_data.holdings.has_instance(instance_id)


## Verbindet die Signale eines Rasters (auch die der Taschen-Fenster).
func _connect_board(board: ItemGridBoard) -> void:
	board.item_selected.connect(_on_item_selected)
	board.move_rejected.connect(_on_move_rejected)
	board.bag_open_requested.connect(_on_bag_open_requested)
	board.quick_move_requested.connect(_on_quick_move_requested)
	board.toast_requested.connect(_window_manager.show_toast)


## Aktives Raster, Lager und die Raster aller offenen Taschen-Fenster.
func _get_all_boards() -> Array[ItemGridBoard]:
	var boards: Array[ItemGridBoard] = [_active_board, _storage_board]
	for window in _window_manager.get_open_windows():
		for content_child in window.get_content().get_children():
			if content_child is BagWindowContent:
				boards.append((content_child as BagWindowContent).get_board())
			elif content_child is StationWindowContent:
				boards.append_array((content_child as StationWindowContent).get_boards())
	return boards


## Die Taschen mit offenem Fenster, das oberste Fenster zuerst (ohne Fenster, die keine Tasche
## sind, wie "Einschmelzen").
func _get_open_bag_ids() -> Array[String]:
	var bag_ids: Array[String] = []
	for window_key in _window_manager.get_open_window_keys_top_first():
		if GameState.has_game() and GameState.save_data.holdings.has_instance(String(window_key)):
			bag_ids.append(String(window_key))
	return bag_ids


## Das Item jeder Tasche mit offenem Fenster bekommt den grünen Innenrand.
func _update_open_bag_marks() -> void:
	var open_bag_ids := _get_open_bag_ids()
	for board in _get_all_boards():
		board.set_open_bag_ids(open_bag_ids)


## Öffnet das Fenster der Tasche oder Station (Doppelklick oder Rechtsklick); ein offenes Fenster
## kommt nach vorne und blinkt.
func _on_bag_open_requested(bag_instance_id: String) -> void:
	var bag_entry := GameState.save_data.holdings.find_entry(bag_instance_id)
	if bag_entry == null:
		return
	var window_key := StringName(bag_instance_id)
	if _window_manager.is_window_open(window_key):
		_window_manager.open_window(window_key, "", "", null, get_global_mouse_position())
		return
	var item := GameState.game_content.get_item(bag_entry.item_id)
	var content: Control = null
	if item is StationItemDef:
		content = _build_station_content(bag_instance_id, item as StationItemDef)
	elif bag_window_content_scene != null:
		content = _build_bag_content(bag_instance_id)
	if content == null:
		return
	_window_manager.open_window(
		window_key,
		item.display_name,
		ui_config.storage_grid_title,
		content,
		get_global_mouse_position()
	)


func _build_bag_content(bag_instance_id: String) -> BagWindowContent:
	var content := bag_window_content_scene.instantiate() as BagWindowContent
	content.setup(bag_instance_id)
	_connect_board(content.get_board())
	content.bag_gone.connect(_on_bag_gone)
	return content


func _build_station_content(
	station_instance_id: String, station_def: StationItemDef
) -> StationWindowContent:
	var content_scene := smelter_window_content_scene
	if station_def.station_type == StationItemDef.StationType.FORGE:
		content_scene = forge_window_content_scene
	elif station_def.station_type == StationItemDef.StationType.JEWELER:
		content_scene = jeweler_window_content_scene
	if content_scene == null:
		return null
	var content := content_scene.instantiate() as StationWindowContent
	content.setup(station_instance_id)
	for compartment_board in content.get_boards():
		_connect_board(compartment_board)
	content.toast_requested.connect(_window_manager.show_toast)
	content.station_gone.connect(_on_bag_gone)
	return content


## Öffnet das Fenster "Einschmelzen" (PRD Einschmelzen 3.4); ist es offen, kommt es nach vorne.
func _on_bulk_salvage_pressed() -> void:
	if not GameState.has_game() or bulk_salvage_content_scene == null:
		return
	var content: Control = null
	if not _window_manager.is_window_open(BULK_SALVAGE_WINDOW):
		content = bulk_salvage_content_scene.instantiate() as Control
	_window_manager.open_window(
		BULK_SALVAGE_WINDOW,
		salvage_ui_config.bulk_window_title,
		ui_config.storage_grid_title,
		content,
		get_global_mouse_position()
	)


func _on_bag_gone(bag_instance_id: String) -> void:
	_window_manager.close_window(StringName(bag_instance_id))


## Shift + Klick (PRD Inventar 4.4): das Item geht ins oberste offene Fenster, das es annimmt, sonst
## ins aktive Raster; ein Item außerhalb des Lagers geht ins Lager.
func _on_quick_move_requested(instance_id: String) -> void:
	var outcome := GameState.quick_move_item(instance_id, _get_open_bag_ids())
	if not outcome.is_ok:
		AudioService.play(SoundEvent.Id.UI_DENY)
		_window_manager.show_toast(outcome.message)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	var plan := outcome as TransferPlan
	if plan.leftover_count > 0:
		_window_manager.show_toast(ui_config.toast_partial_text)
		return
	_window_manager.show_toast(
		ui_config.toast_moved_into_format % _get_container_title(plan.target_container_id)
	)


## Der Name eines Containers für die Kurzmeldung: Titel des Rasters, Name der Tasche oder der
## Station, zu der ein Fach gehört.
func _get_container_title(container_id: String) -> String:
	if container_id == ContainerIds.ACTIVE:
		return ui_config.active_grid_title
	if container_id == ContainerIds.STORAGE:
		return ui_config.storage_grid_title
	var owner_id := container_id
	if ContainerIds.is_compartment(container_id):
		owner_id = ContainerIds.get_station_id(container_id)
	var bag_entry := GameState.save_data.holdings.find_entry(owner_id)
	return GameState.game_content.get_item(bag_entry.item_id).display_name


## Beute, die keinen Platz fand (Dungeon-Ende): "Lager voll - 12 Kupfererz verloren".
func _on_dungeon_loot_lost(lost_quantities: Dictionary[String, int]) -> void:
	var messages: Array[String] = []
	for item_id in lost_quantities:
		var item_name := GameState.game_content.get_display_name(item_id)
		messages.append(ui_config.toast_loot_lost_format % [lost_quantities[item_id], item_name])
	_window_manager.show_toast(" · ".join(messages))


## Rechtsklick auf ein Stück: Detail-Fenster, und eine offene Schmiede legt es in ihre Werkbank.
func _on_item_selected(instance_id: String) -> void:
	_select(instance_id)
	for window in _window_manager.get_open_windows():
		for content_child in window.get_content().get_children():
			if content_child is StationWindowContent:
				(content_child as StationWindowContent).take_selected_piece(instance_id)


func _on_move_rejected(message: String) -> void:
	_error_label.text = ui_config.move_failed_format % message
	_error_label.visible = true


## Die Zeilen "Belegt X / Y Felder" unter den Rastern (PRD Inventar 3.1). Ohne Feature-Flag
## `inventory_labels` oder vor dem Laden bleiben sie leer.
func _update_occupancy() -> void:
	if GameState.game_content != null:
		_update_storage_header()
	var labels: Dictionary[GridLayouts.GridName, Label] = {
		GridLayouts.GridName.ACTIVE: _active_occupancy_label,
		GridLayouts.GridName.STORAGE: _storage_occupancy_label,
	}
	var is_shown := GameState.has_game() and GameState.game_content.feature_flags.inventory_labels
	for grid_name: GridLayouts.GridName in labels:
		labels[grid_name].visible = is_shown
		if is_shown:
			labels[grid_name].text = _build_occupancy_text(grid_name)


## Was das aktive Raster als Nächstes wachsen lässt (PRD Gold 3.4b).
func _update_growth_goal() -> void:
	var goal_text := ""
	if GameState.has_game():
		goal_text = ActiveGridGrowth.describe_next_goal(
			GameState.save_data.boss_records,
			GameState.game_content.inventory_grid_config.active_grid_growth,
			GameState.game_content.dungeon.info_ui.boss_conditions
		)
	_active_growth_label.text = goal_text
	_active_growth_label.visible = not goal_text.is_empty()


func _build_occupancy_text(grid_name: GridLayouts.GridName) -> String:
	var game_content := GameState.game_content
	var holdings := GameState.save_data.holdings
	var container_id := ContainerIds.of_grid(grid_name)
	var container_def := holdings.get_container_def(container_id, game_content)
	var entries := holdings.get_container_entries(container_id)
	var occupied_cells := InventoryGrid.count_occupied_cells(
		entries, game_content.get_item_shapes_by_item_id(), container_def.frames_as_outline
	)
	var total := container_def.size.x * container_def.size.y
	var text := ui_config.occupancy_format % [occupied_cells, total]
	if grid_name != GridLayouts.GridName.ACTIVE:
		return text
	# Wie viel umrahmt ist und ob das volle Raster seinen Bonus gibt (PRD_Rahmen_Umrandung 3.3).
	var frames := CharacterStats.compute_frame_bonus(
		entries,
		game_content,
		GameState.save_data.meta_progression.frame_types,
		holdings.growth.active_rows
	)
	if frames.frame_statuses.is_empty():
		return text
	if frames.is_grid_full:
		var percent := UpgradeStrengthTexts.format_number(frames.full_grid_bonus * 100.0)
		return text + ui_config.full_frame_format.format({"percent": percent})
	return (
		text + ui_config.framed_format.format({"framed": frames.framed_cell_count, "total": total})
	)


## Der Knopf "Öffnen als: ..." (PRD Inventar 3.4) zeigt die aktuelle Art der Fenster.
func _update_open_mode_button() -> void:
	var mode_text := ui_config.open_mode_floating_text
	if _window_manager.get_mode() == WindowOpenMode.Mode.SIDEBAR:
		mode_text = ui_config.open_mode_sidebar_text
	_open_mode_button.text = ui_config.open_mode_button_format % mode_text


func _on_open_mode_pressed() -> void:
	if _window_manager.get_mode() == WindowOpenMode.Mode.FLOATING:
		_window_manager.set_mode(WindowOpenMode.Mode.SIDEBAR)
	else:
		_window_manager.set_mode(WindowOpenMode.Mode.FLOATING)


func _on_load_state_changed(_new_state: int) -> void:
	_update_occupancy()
	_update_growth_goal()


func _on_grid_changed() -> void:
	_update_occupancy()
	_error_label.visible = false
	if not _selected_instance_id.is_empty() and not _is_in_a_grid(_selected_instance_id):
		_select("")
