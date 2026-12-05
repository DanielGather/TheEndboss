class_name ItemGridBoard
extends Control
## Ein Raster mit Items (`GridBoard` in GridBoard.tsx und `resolveDropTarget` in InventoryGrids.tsx
## in TheIdle): Es zeichnet Zellen und Rahmen (der Rahmen des aktiven Rasters ist grün: Dessen
## Items zählen für die Werte), hat ein `GridItemView` je Item seines Rasters und ist das Ziel von
## Godots Drag & Drop (Regel 10). Farben und Maße stehen in der `InventoryGridUiConfig`
## (Beschluss 40).
##
## Ziehen und Ablegen:
## - `_can_drop_data(at_position, data)` ruft Godot bei jeder Mausbewegung über dem Raster. Das
##   Raster rechnet die Zelle unter dem Zeiger (`GridGeometry.pointer_to_grid_position`; das Item
##   hängt mit der Mitte am Zeiger, `isPointerInside` der Referenz übernimmt Godot) und FRAGT den
##   `GameState` (`check_grid_move`: die Entscheidung der Domain, `plan_grid_move`); es rechnet
##   nichts selbst. Die Zielzellen färben sich grün (passt) oder rot (passt nicht), nur die Zellen
##   im Raster.
## - `_drop_data` ruft `GameState.move_grid_item`. Ungültig ändert nichts, das Raster meldet den
##   Grund (`move_rejected`). Die Werte ändern sich sofort: `GameState` meldet `stats_changed`,
##   wenn sich das aktive Raster ändert.
## - Die Drehung (Action `rotate_item`, Beschluss 38) ändert `GridDragData`; das Raster hört auf
##   `rotation_changed` und rechnet die Vorschau an der letzten Zeigerposition neu, denn ohne neue
##   Mausbewegung ruft Godot `_can_drop_data` nicht noch einmal.
##
## Das Raster ist ein Panel (PATTERNS 21): `refresh()` liest den `GameState` (einmal in `_ready()`
## und bei `grid_changed`, `item_upgrades_changed`, `load_state_changed`) und baut die Items neu. Es
## hält keinen Spielzustand, nur den der Oberfläche (die per Rechtsklick gewählte Instanz).

## Der Spieler hat ein Item dieses Rasters per Rechtsklick gewählt (fürs Verbessern).
signal item_selected(instance_id: String)
## Ein Ablegen wurde abgelehnt; `message` ist die Meldung der Domain (`GRID_*`).
signal move_rejected(message: String)
## Der Spieler will eine Tasche öffnen (Doppelklick oder Rechtsklick auf die Tasche).
signal bag_open_requested(instance_id: String)
## Der Spieler hat ein Item mit Shift angeklickt (schnell verschieben, PRD Inventar 4.4).
signal quick_move_requested(instance_id: String)
## Eine Kurzmeldung für den Spieler ("→ Erzbeutel", "Nicht alles passte hinein").
signal toast_requested(message: String)

## Was das Ablegen tut: verschieben, in eine Tasche legen oder auf einen Stapel legen.
enum DropKind {
	MOVE,
	TRANSFER,
	MERGE,
}

## Welches Raster dieses ist (aktiv oder Lager). Bei dem Innenraster einer Tasche das Lager, damit
## es nicht wie das aktive Raster aussieht.
@export var grid_name: GridLayouts.GridName = GridLayouts.GridName.ACTIVE
## Farben und Maße des Rasters.
@export var ui_config: InventoryGridUiConfig
## Ein Item im Raster (`GridItemView`).
@export var item_view_scene: PackedScene
## Farben, Maße und Texte der Rahmen (Juwelier): Bonusfelder, Füllstand, Leuchten, Vorschau.
@export var frame_ui_config: FrameUiConfig
## Die Texte der Schmiede, für die Wirkung der Zusätze im Infokasten.
@export var forge_ui_config: ForgeUiConfig
## Texte von Gold und Verkaufen, für die Zeile "Verkaufswert" im Infokasten.
@export var sale_ui_config: SaleUiConfig

## Zeigt das Raster das Innere einer Tasche, deren Instanz-ID; leer = es zeigt das Raster
## `grid_name`. Wer es setzt, tut das vor dem Einhängen in den Baum.
var bag_instance_id: String = ""

var _selected_instance_id: String = ""
## Die Taschen, deren Fenster offen sind (ihr Item bekommt den grünen Innenrand).
var _open_bag_ids: Array[String] = []
## Die Daten des Ziehens, dessen Vorschau gerade gezeigt wird (null = keine Vorschau).
var _tracked_drag_data: GridDragData = null
var _last_drop_position: Vector2 = Vector2.ZERO
var _is_preview_valid: bool = false
## Die Rahmenboni des aktiven Rasters (leer im Lager und ohne das Feature Juwelier).
var _frame_result: FrameBonusResult = FrameBonusResult.new()
## Die Rahmen dieses Rasters, wie die Rahmen-Schicht sie zeichnet.
var _frame_displays: Array[FrameDisplay] = []
## Die Rahmen-Items dieses Rasters je Instanz (für Name und Boni im Infokasten).
var _frame_items: Dictionary[String, GridEquipmentItemDef] = {}

@onready var _items: Control = %Items
@onready var _frame_layer: FrameBonusLayer = %FrameLayer
@onready var _preview_layer: GridPreviewLayer = %PreviewLayer


func _ready() -> void:
	_preview_layer.configure(ui_config.cell_size_px, _get_origin())
	_frame_layer.configure(ui_config.cell_size_px, _get_origin(), frame_ui_config)
	_update_size()
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.grid_changed.connect(refresh)
	GameState.item_upgrades_changed.connect(refresh)
	GameState.relics_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	_untrack_drag()


## Liest den `GameState` und baut die Items dieses Rasters neu. Vor dem Laden bleibt das Raster
## leer.
func refresh() -> void:
	_update_size()
	for old_view in _items.get_children():
		# Erst aus dem Baum nehmen (dann kennt Godot das Item nicht mehr: Maus, Fokus, Tooltip), dann
		# am Ende des Bildes freigeben. Sofort freigeben geht nicht: Shift + Klick ändert den
		# Besitz aus dem Signal des Items heraus, und ein Objekt, das gerade ein Signal sendet, ist
		# gesperrt.
		_items.remove_child(old_view)
		old_view.queue_free()
	_frame_result = FrameBonusResult.new()
	_frame_displays = []
	_frame_items = {}
	_frame_layer.show_frames(_frame_displays)
	_frame_layer.show_full_grid(false, Vector2i.ZERO)
	if not GameState.has_game():
		return

	var game_content := GameState.game_content
	var entries := _get_entries()
	# Rahmen wirken nur im aktiven Raster; ohne das Feature Juwelier zeigt das Raster keinen.
	if grid_name == GridLayouts.GridName.ACTIVE:
		_frame_result = CharacterStats.compute_frame_bonus(
			entries,
			game_content,
			GameState.save_data.meta_progression.frame_types,
			GameState.save_data.holdings.growth.active_rows
		)
	var is_jewelcrafting_on := CharacterStats.is_jewelcrafting_enabled(game_content)
	for grid_entry in entries:
		var item := game_content.get_item(grid_entry.item_id) as GridEquipmentItemDef
		if is_jewelcrafting_on and item != null and item.shape != null and item.frame != null:
			_frame_items[grid_entry.instance_id] = item
	# Rahmen zuletzt: Ihr Griff liegt über den Items (PRD_Rahmen_Umrandung 4); als Umrandung nimmt
	# ein Rahmen die Maus nur am Griff an, ein Klick daneben trifft das Item darunter.
	var frames_last: Array[GridItemEntry] = []
	var frames: Array[GridItemEntry] = []
	for grid_entry in entries:
		if _frame_items.has(grid_entry.instance_id):
			frames.append(grid_entry)
		else:
			frames_last.append(grid_entry)
	frames_last.append_array(frames)
	for grid_entry in frames_last:
		var item := game_content.get_item(grid_entry.item_id)
		# Ein Item ohne Form meldet `GameContent.validate()`; hier gibt es nichts zu zeigen.
		if item == null or item.get_shape() == null:
			continue
		_add_item_view(grid_entry, item)
		if _frame_items.has(grid_entry.instance_id):
			_frame_displays.append(_build_frame_display(grid_entry, item as GridEquipmentItemDef))
	_frame_layer.show_frames(_frame_displays)
	_frame_layer.show_full_grid(_is_outline_grid() and _frame_result.is_grid_full, _get_grid_size())
	queue_redraw()


## Markiert das Item mit dieser Instanz-ID als gewählt; eine leere ID oder eine, die nicht in diesem
## Raster liegt, markiert nichts. Die Wahl bleibt über ein `refresh()` erhalten.
func set_selected_instance_id(instance_id: String) -> void:
	_selected_instance_id = instance_id
	for view in _items.get_children():
		(view as GridItemView).set_selected(
			not instance_id.is_empty() and view.instance_id == instance_id
		)


## Der Name dieses Containers (`ContainerIds`): "active", "storage" oder die Instanz-ID der Tasche.
func get_container_id() -> String:
	if not bag_instance_id.is_empty():
		return bag_instance_id
	return ContainerIds.of_grid(grid_name)


## Setzt, welche Taschen ein offenes Fenster haben: Ihr Item im Raster bekommt den grünen
## Innenrand.
func set_open_bag_ids(open_bag_ids: Array[String]) -> void:
	_open_bag_ids = open_bag_ids.duplicate()
	for view in _items.get_children():
		(view as GridItemView).set_open(_open_bag_ids.has((view as GridItemView).instance_id))


## Die Ansichten der Items in diesem Raster.
func get_item_views() -> Array[GridItemView]:
	var views: Array[GridItemView] = []
	for view in _items.get_children():
		views.append(view as GridItemView)
	return views


## Die Farbe des Rahmens: grün beim aktiven Raster (dessen Items zählen), sonst die normale.
func get_border_color() -> Color:
	# Liegt jedes Feld des aktiven Rasters in einer Rahmen-Fläche, ist der Rand golden (Daniel
	# 23.11.2026); die Rahmen-Schicht lässt ihn außen glänzen.
	if _is_outline_grid() and _frame_result.is_grid_full:
		return frame_ui_config.full_grid_border_color
	if grid_name == GridLayouts.GridName.ACTIVE:
		return ui_config.active_grid_border_color
	return ui_config.grid_border_color


## Wird gerade eine Vorschau gezeigt (mindestens eine Zielzelle im Raster)?
func has_preview() -> bool:
	return not _preview_layer.cells.is_empty()


## Die Zielzellen der Vorschau (nur die im Raster).
func get_preview_cells() -> Array[Vector2i]:
	return _preview_layer.cells


## Passt das gezogene Item an die Stelle der Vorschau? Die Antwort der Domain.
func is_preview_valid() -> bool:
	return _is_preview_valid


## Die Farbe der Vorschau: grün (gültig) oder rot (ungültig) aus der Config.
func get_preview_color() -> Color:
	return _preview_layer.color


## Die Rahmen, die dieses Raster zeigt (nur mit dem Feature Juwelier).
func get_frame_displays() -> Array[FrameDisplay]:
	return _frame_displays


## Die Rahmen-Schicht (Bonusfelder, Füllstand, Leuchten, Hervorhebung beim Ziehen).
func get_frame_layer() -> FrameBonusLayer:
	return _frame_layer


## Nimmt die Vorschau weg und hört nicht mehr auf die Drehung des Ziehens.
func clear_preview() -> void:
	_frame_layer.clear_highlight()
	_preview_layer.clear()
	_is_preview_valid = false
	_untrack_drag()


func _draw() -> void:
	var grid_size := _get_grid_size()
	if grid_size == Vector2i.ZERO:
		return

	var cell_edge := float(ui_config.cell_size_px)
	var border := float(ui_config.grid_border_width_px)
	var line := float(ui_config.grid_line_width_px)
	var inner_extent := Vector2(grid_size) * cell_edge

	for column in range(1, grid_size.x):
		var line_origin := Vector2(border + column * cell_edge, border)
		draw_rect(Rect2(line_origin, Vector2(line, inner_extent.y)), ui_config.grid_line_color)
	for row in range(1, grid_size.y):
		var line_origin := Vector2(border, border + row * cell_edge)
		draw_rect(Rect2(line_origin, Vector2(inner_extent.x, line)), ui_config.grid_line_color)

	var outer_extent := inner_extent + Vector2(2.0 * border, 2.0 * border)
	var frame_color := get_border_color()
	draw_rect(Rect2(0.0, 0.0, outer_extent.x, border), frame_color)
	draw_rect(Rect2(0.0, outer_extent.y - border, outer_extent.x, border), frame_color)
	draw_rect(Rect2(0.0, 0.0, border, outer_extent.y), frame_color)
	draw_rect(Rect2(outer_extent.x - border, 0.0, border, outer_extent.y), frame_color)


## Godot fragt, bei jeder Mausbewegung über dem Raster, ob das gezogene Item hier abgelegt werden
## dürfte. Die Antwort kommt vom `GameState` (Domain); nebenbei färbt sich die Vorschau.
func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if not data is GridDragData or not GameState.has_game():
		return false

	var drag_data: GridDragData = data
	_track_drag(drag_data, at_position)
	return _update_preview(drag_data, at_position)


## Godot ruft das beim Loslassen über dem Raster, wenn `_can_drop_data` ja gesagt hat. Ein
## abgelehntes Verschieben ändert nichts und wird gemeldet.
func _drop_data(at_position: Vector2, data: Variant) -> void:
	if not data is GridDragData:
		return

	var drag_data: GridDragData = data
	var drop := _build_drop(at_position, drag_data)
	clear_preview()
	var outcome := _execute_drop(drop, drag_data)
	if not outcome.is_ok:
		AudioService.play(SoundEvent.Id.UI_DENY)
		move_rejected.emit(outcome.message)
		return
	if outcome is EssenceMergePlan:
		announce_essence_merge(outcome as EssenceMergePlan)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	if outcome is TransferPlan:
		_announce_transfer(outcome as TransferPlan, drop)


## Führt das Ablegen aus: verschieben, in eine Tasche legen oder Stapel zusammenlegen.
func _execute_drop(drop: _Drop, drag_data: GridDragData) -> Outcome:
	match drop.kind:
		DropKind.TRANSFER:
			return GameState.transfer_item(drag_data.instance_id, drop.target_instance_id)
		DropKind.MERGE:
			return GameState.merge_stacks(drag_data.instance_id, drop.target_instance_id)
	return GameState.move_grid_item(drop.move)


## Nach dem Zusammenführen von Essenzen (PRD Essenzen 3): Ton, Kurzmeldung mit dem Entstandenen
## und ein kurzes Aufleuchten der neuen Essenzen in diesem Raster.
func announce_essence_merge(plan: EssenceMergePlan) -> void:
	var game_content := GameState.game_content
	var config := game_content.essence_config
	AudioService.play(SoundEvent.Id.ESSENCE_MERGED)
	var parts: Array[String] = []
	for item_id in plan.created_counts:
		parts.append(
			(
				config.toast_merged_format
				% [plan.created_counts[item_id], game_content.get_display_name(item_id)]
			)
		)
	toast_requested.emit(config.toast_separator.join(parts))
	var holdings := GameState.save_data.holdings
	for view in get_item_views():
		var grid_entry := holdings.find_entry(view.instance_id)
		if grid_entry == null or not plan.created_counts.has(grid_entry.item_id):
			continue
		view.modulate = config.merge_flash_color
		view.create_tween().tween_property(view, "modulate", Color.WHITE, config.merge_flash_s)


## Die Kurzmeldung nach dem Hineinlegen: wohin es ging, oder dass nur ein Teil hineinpasste.
func _announce_transfer(plan: TransferPlan, drop: _Drop) -> void:
	if plan.leftover_count > 0:
		toast_requested.emit(ui_config.toast_partial_text)
		return
	if drop.kind == DropKind.TRANSFER:
		var target_entry := GameState.save_data.holdings.find_entry(drop.target_instance_id)
		var target_item := GameState.game_content.get_item(target_entry.item_id)
		toast_requested.emit(ui_config.toast_moved_into_format % target_item.display_name)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		clear_preview()
	elif what == NOTIFICATION_MOUSE_EXIT and not _is_pointer_over_grid():
		# Beim Ziehen wechselt Godot beim Zeiger über einem Item im Raster zwischen "betreten" und
		# "verlassen": Nur ein Verlassen mit dem Zeiger wirklich außerhalb löscht die Vorschau.
		clear_preview()


func _get_origin() -> Vector2:
	var border := float(ui_config.grid_border_width_px)
	return Vector2(border, border)


## Die Größe des Rasters; die eines Taschen-Inneren kommt aus der Tasche (Null, wenn es sie nicht
## (mehr) gibt).
func _get_grid_size() -> Vector2i:
	if GameState.game_content == null:
		return Vector2i.ZERO
	if not GameState.has_game():
		if not bag_instance_id.is_empty():
			return Vector2i.ZERO
		return GameState.game_content.inventory_grid_config.get_grid_size(grid_name)
	var container_def := GameState.save_data.holdings.get_container_def(
		get_container_id(), GameState.game_content
	)
	return Vector2i.ZERO if container_def == null else container_def.size


## Das Raster ist so groß wie seine Zellen plus Rahmen: ein Container kann es nicht kleiner machen.
func _update_size() -> void:
	var border := float(ui_config.grid_border_width_px)
	custom_minimum_size = (
		Vector2(_get_grid_size()) * float(ui_config.cell_size_px)
		+ Vector2(2.0 * border, 2.0 * border)
	)
	queue_redraw()


func _get_entries() -> Array[GridItemEntry]:
	return GameState.save_data.holdings.get_container_entries(get_container_id())


## Eine Ansicht für diesen Eintrag. Ausrüstung bekommt Werte und Qualität, ein Relikt seinen Look
## (Stufe, Wurf), Material eine Mengenzahl, eine Tasche Marke, Streifen und ihre Zeilen im
## Infokasten.
func _add_item_view(grid_entry: GridItemEntry, item: ItemDef) -> void:
	var view := item_view_scene.instantiate() as GridItemView
	view.is_mirror_allowed = GameState.game_content.inventory_grid_config.allow_mirror
	view.show_label = GameState.game_content.feature_flags.inventory_labels
	view.container_id = get_container_id()
	var upgrade_level := 0
	var item_stats := StatBlock.new()
	var equipment := item as GridEquipmentItemDef
	if equipment != null:
		upgrade_level = ItemUpgrade.get_item_upgrade_level(
			GameState.save_data.item_upgrades, grid_entry.instance_id
		)
		var quality_tier := ItemQuality.get_tier(
			GameState.save_data.item_qualities, grid_entry.instance_id
		)
		item_stats = CharacterStats.compute_item_stats(
			item.id,
			upgrade_level,
			GameState.game_content,
			_frame_result.get_stat_bonus(grid_entry.instance_id),
			GameState.game_content.quality_config.get_stat_factor(quality_tier),
			_refine_bonus_of(grid_entry.instance_id)
		)
		_set_frame_look(view, grid_entry, equipment)
		view.extra_tooltip_lines.append_array(_build_refinement_lines(grid_entry.instance_id))
		_set_sockets(view, grid_entry, equipment, quality_tier)
		if equipment is StaffItemDef:
			_set_staff_runes(view, grid_entry, equipment as StaffItemDef, quality_tier)
		view.sale_line = _build_sale_line(item.id, quality_tier)
		if sale_ui_config != null:
			view.sale_color = sale_ui_config.gold_color
		view.quality_look = QualityLook.create(
			equipment,
			quality_tier,
			GameState.save_data.item_artwork_effects.get(grid_entry.instance_id, ""),
			GameState.game_content
		)
	elif item is RelicItemDef:
		var relic := (item as RelicItemDef).relic
		var rolls_t: PackedFloat32Array = GameState.get_relics().relic_rolls.get(
			grid_entry.instance_id, PackedFloat32Array()
		)
		view.quality_look = RelicLook.create(relic, rolls_t, GameState.game_content)
		view.value_text = relic.get_badge_text(rolls_t)
	elif item is CorruptedRuneItemDef:
		_set_corrupted_rune(view, grid_entry, item as CorruptedRuneItemDef)
	elif item is TriggerRuneItemDef:
		view.extra_tooltip_lines = RuneTexts.build_trigger_item_lines(
			item as TriggerRuneItemDef, GameState.game_content, GameState.game_content.runes.ui
		)
	elif item is RuneItemDef:
		var loadout := GameState.get_staff_loadout() as StaffLoadout
		view.extra_tooltip_lines = RuneTexts.build_item_lines(
			item as RuneItemDef,
			GameState.game_content,
			GameState.game_content.runes.ui,
			loadout.skill_rune if loadout != null else null
		)
	else:
		view.extra_tooltip_lines = _build_container_lines(grid_entry, item)
		if _opens_window(item):
			view.hint_tooltip_lines = [ui_config.tooltip_bag_hint] as Array[String]
		view.has_stripes = ItemCategory.is_container_kind(ItemCategory.of(item))
		view.marker_text = _build_marker_text(grid_entry, item)
	_items.add_child(view)
	view.show_entry(grid_entry, grid_name, item, item_stats, upgrade_level)
	view.position = (
		_get_origin() + Vector2(grid_entry.get_position()) * float(ui_config.cell_size_px)
	)
	if _frame_items.has(grid_entry.instance_id):
		_show_as_outline(view, grid_entry, item as GridEquipmentItemDef)
	view.set_selected(grid_entry.instance_id == _selected_instance_id)
	view.set_open(_open_bag_ids.has(grid_entry.instance_id))
	view.selected.connect(_on_item_selected)
	view.activated.connect(_on_item_activated)
	view.quick_move_requested.connect(_on_quick_move_requested)


## "Verkaufswert: 6 Gold" (PRD Gold 4); ohne Goldwerte im Inhalt keine Zeile.
func _build_sale_line(item_id: String, quality_tier: ItemQuality.Tier) -> String:
	if sale_ui_config == null or GameState.game_content.gold_config == null:
		return ""
	var sale_value := ItemSaleValue.get_value(item_id, quality_tier, GameState.game_content)
	return sale_ui_config.tooltip_format.format({"gold": sale_ui_config.format_gold(sale_value)})


## Die Marke oben links: bei einer Tasche ihre Innengröße ("▦ 5×4"), bei einer Station "⚒", sonst
## keine.
func _build_marker_text(grid_entry: GridItemEntry, item: ItemDef) -> String:
	if item is StationItemDef:
		return ui_config.station_marker_text
	var bag := item as BagItemDef
	if bag == null or bag.container_def == null:
		return ""
	var inner := _get_bag_size(grid_entry, bag)
	return ui_config.bag_marker_format % [inner.x, inner.y]


## Zeilen im Infokasten: bei einem Stapel "27 / 50 im Stapel", bei einer Tasche Innengröße und
## Filter und der Hinweis zum Öffnen.
## Öffnet ein Doppelklick dieses Item in einem Fenster (eine Tasche mit Innenraster, eine Station)?
func _opens_window(item: ItemDef) -> bool:
	var bag := item as BagItemDef
	return item is StationItemDef or (bag != null and bag.container_def != null)


func _build_container_lines(grid_entry: GridItemEntry, item: ItemDef) -> Array[String]:
	var lines: Array[String] = []
	var stackable := item as StackableItemDef
	if stackable != null:
		lines.append(
			ui_config.tooltip_stack_format.format(
				{"count": grid_entry.count, "max": stackable.stack_max}
			)
		)
	var bag := item as BagItemDef
	if bag != null and bag.container_def != null:
		var inner := _get_bag_size(grid_entry, bag)
		lines.append(
			ui_config.tooltip_bag_format.format(
				{
					"width": inner.x,
					"height": inner.y,
					"filter": _build_filter_text(bag.container_def)
				}
			)
		)
	if forge_ui_config != null:
		lines.append_array(
			ForgeAdditiveText.build_lines(GameState.game_content, forge_ui_config, item.id)
		)
	return lines


## Die Innengröße dieser Tasche samt Ausbau.
func _get_bag_size(grid_entry: GridItemEntry, bag: BagItemDef) -> Vector2i:
	var growth := GameState.save_data.holdings.growth
	return growth.grow_bag(grid_entry.instance_id, bag.container_def).size


## Die erlaubten Kategorien einer Tasche als Text ("Material, Schmuck"), "Alles" ohne Filter.
func _build_filter_text(container_def: ContainerDef) -> String:
	if container_def.accepted_categories.is_empty() and container_def.accepted_item_ids.is_empty():
		return ui_config.bag_filter_all_text
	var names: Array[String] = []
	for kind in container_def.accepted_categories:
		names.append(ui_config.get_kind_text(kind))
	# Einzeln genannte Items (z. B. die Taschen, die ein Rucksack aufnimmt) mit ihrem Namen.
	for accepted_id in container_def.accepted_item_ids:
		var accepted_item := GameState.game_content.get_item(accepted_id)
		names.append(accepted_id if accepted_item == null else accepted_item.display_name)
	return ui_config.bag_filter_separator.join(names)


## Rahmenfarbe und Zusatzzeilen des Infokastens: für einen Rahmen sein Typ, seine Boni und der
## Stand, für ein Item der Bonus seines Rahmens und der des voll umrahmten Rasters.
func _set_frame_look(
	view: GridItemView, grid_entry: GridItemEntry, item: GridEquipmentItemDef
) -> void:
	var game_content := GameState.game_content
	if not CharacterStats.is_jewelcrafting_enabled(game_content):
		return
	if item.frame != null:
		view.tile_tint = _dim_if_in_storage(frame_ui_config.frame_color)
		var status: FrameStatus = _frame_result.frame_statuses.get(grid_entry.instance_id, null)
		var type_def := _get_frame_type(grid_entry.instance_id)
		view.extra_tooltip_lines = FrameTooltipLines.for_frame(
			type_def, item.shape, status, game_content.frame_types, frame_ui_config
		)
		return

	var lines: Array[String] = []
	var frame_instance_id: String = _frame_result.frame_of_item.get(grid_entry.instance_id, "")
	if not frame_instance_id.is_empty() and _frame_items.has(frame_instance_id):
		lines.append(
			FrameTooltipLines.for_item_in_frame(
				_frame_items[frame_instance_id].display_name,
				_frame_result.frame_statuses[frame_instance_id],
				game_content.frame_types,
				frame_ui_config
			)
		)
	if _frame_result.is_grid_full:
		lines.append(FrameTooltipLines.for_full_grid(game_content.frame_types, frame_ui_config))
	view.extra_tooltip_lines = lines


func _get_frame_type(frame_instance_id: String) -> FrameTypeDef:
	return FrameTypeRoll.resolve(
		frame_instance_id,
		GameState.save_data.meta_progression.frame_types,
		GameState.game_content.frame_types
	)


func _refine_bonus_of(instance_id: String) -> StatBlock:
	var refinement := GameState.save_data.meta_progression.get_refinement(instance_id)
	return null if refinement == null else refinement.get_stat_bonus()


## Die Zeilen "Veredelt: Leben +10 %" und "Extra-Sockel: +1" (PRD Essenzen 2).
func _build_refinement_lines(instance_id: String) -> Array[String]:
	var lines: Array[String] = []
	var refinement := GameState.save_data.meta_progression.get_refinement(instance_id)
	var config := GameState.game_content.essence_config
	if refinement == null or config == null:
		return lines
	for stat_key in refinement.stat_bonuses:
		lines.append(
			(
				config.tooltip_refined_format
				% [
					Stats.get_definition(stat_key).label,
					roundi(refinement.stat_bonuses[stat_key] * 100.0)
				]
			)
		)
	if refinement.extra_sockets > 0:
		lines.append(config.tooltip_extra_sockets_format % refinement.extra_sockets)
	return lines


## Eine verderbte Rune (PRD Barriere/Schwarzglut/Verderben 6.4): ihr Zusatzbonus als Zeile in seiner
## Akzentfarbe, darunter wozu sie passt und ihre Wirkung.
func _set_corrupted_rune(
	view: GridItemView, grid_entry: GridItemEntry, item: CorruptedRuneItemDef
) -> void:
	var game_content := GameState.game_content
	var ui := game_content.runes.ui
	var piece := GameState.get_corrupted_runes().get_rune(grid_entry.instance_id)
	var bonus := RuneTexts.find_bonus(piece, game_content)
	if bonus != null:
		view.accent_tooltip_line = game_content.runes.corruption.bonus_line_format.format(
			{"bonus": bonus.display_name}
		)
		view.accent_tooltip_color = bonus.accent_color
	view.corrupted_bonus = bonus
	view.extra_tooltip_lines = RuneTexts.build_corrupted_item_lines(item, ui, bonus)
	view.detail_tooltip_lines = RuneTexts.build_corrupted_detail_lines(
		item.support_rune, item.level, bonus, game_content
	)


## Sockel-Punkte und die Zeilen der Sockel unter den übrigen Zeilen (PRD_Sockel_Praegen 5.3).
## Ein Stab zeigt seine Runenplätze als Punkte (wie Sockel) und im Infokasten seine Eigenschaft in
## seiner Akzentfarbe, die Plätze und die Runen darin.
func _set_staff_runes(
	view: GridItemView,
	grid_entry: GridItemEntry,
	staff: StaffItemDef,
	quality_tier: ItemQuality.Tier
) -> void:
	var game_content := GameState.game_content
	if game_content.runes == null or game_content.staff_config == null:
		return
	var rune_set := GameState.get_staff_runes().get_set(grid_entry.instance_id)
	var staff_rules := GameState.get_staff_rune_rules()
	var pips := RuneWordPips.build(
		staff,
		quality_tier,
		rune_set,
		game_content,
		grid_entry.instance_id,
		GameState.get_corrupted_runes(),
		staff_rules
	)
	view.socket_colors = pips.colors
	view.socket_links = pips.links
	view.socket_link_colors = pips.link_colors
	view.socket_pips_along_shape = true
	view.accent_tooltip_line = StaffTexts.describe_trait(staff, game_content.staff_config)
	view.accent_tooltip_color = staff.accent_color
	view.extra_tooltip_lines.append_array(
		RuneTexts.build_staff_lines(
			staff,
			quality_tier,
			rune_set,
			game_content,
			game_content.runes.ui,
			grid_entry.instance_id,
			GameState.get_corrupted_runes(),
			staff_rules
		)
	)


func _set_sockets(
	view: GridItemView,
	grid_entry: GridItemEntry,
	equipment: GridEquipmentItemDef,
	quality_tier: ItemQuality.Tier
) -> void:
	var game_content := GameState.game_content
	var sockets := ItemSockets.of(
		grid_entry.instance_id,
		equipment,
		quality_tier,
		GameState.get_relics(),
		game_content,
		GameState.save_data.meta_progression.get_extra_sockets(grid_entry.instance_id)
	)
	view.socket_colors = SocketPips.build_colors(sockets, game_content)
	view.socket_links = SocketPips.build_links(sockets)
	view.socket_lines = SocketPips.build_lines(sockets, game_content)
	view.detail_tooltip_lines = SocketPips.build_detail_lines(sockets, game_content)


func _dim_if_in_storage(color: Color) -> Color:
	var shown_color := color
	if grid_name == GridLayouts.GridName.STORAGE:
		shown_color.a *= frame_ui_config.storage_dim_factor
	return shown_color


## Liegen Rahmen in diesem Raster als Umrandung (das aktive Raster, PRD_Rahmen_Umrandung 3.1)?
func _is_outline_grid() -> bool:
	return bag_instance_id.is_empty() and grid_name == GridLayouts.GridName.ACTIVE


## Der Rahmen als Umrandung (in jedem Raster, Daniel 23.11.2026): Sein Griff nimmt die Maus an,
## außerhalb des aktiven Rasters auch seine Fläche (die er dort belegt); steht sie darauf, hebt die
## Ebene die Umrandung hervor.
func _show_as_outline(
	view: GridItemView, grid_entry: GridItemEntry, item: GridEquipmentItemDef
) -> void:
	var cell_size := float(ui_config.cell_size_px)
	var display := _build_frame_display(grid_entry, item)
	var handle := display.get_handle_rect(cell_size, frame_ui_config.handle_size_px)
	handle.position -= Vector2(grid_entry.get_position()) * cell_size
	var hit_cells: Array[Vector2i] = []
	if not _is_outline_grid():
		for bonus_cell in display.bonus_cells:
			hit_cells.append(bonus_cell - grid_entry.get_position())
	view.show_as_outline(handle, hit_cells)
	view.mouse_entered.connect(_frame_layer.show_hovered.bind(grid_entry.instance_id))
	view.mouse_exited.connect(_frame_layer.show_hovered.bind(""))


## Der Rahmen mit seinen Feldern im Raster, überall als Umrandung; im aktiven Raster mit Füllstand,
## sonst mit gedämpft getönter Fläche und ohne.
func _build_frame_display(grid_entry: GridItemEntry, item: GridEquipmentItemDef) -> FrameDisplay:
	var placement := grid_entry.get_placement()
	var frame_shape := item.shape.get_cells()
	var frame_cells := InventoryGrid.get_occupied_cells(frame_shape, placement)
	var bonus_cells := InventoryGrid.get_bonus_cells(
		frame_shape, item.shape.get_bonus_cells(), placement
	)
	var status: FrameStatus = _frame_result.frame_statuses.get(grid_entry.instance_id, null)
	var type_color := _get_frame_type(grid_entry.instance_id).accent_color
	if status == null:
		return FrameDisplay.create(
			grid_entry.instance_id, frame_cells, bonus_cells, "", false, true, true, type_color
		)

	var fill_format := (
		frame_ui_config.complete_fill_format if status.is_complete else frame_ui_config.fill_format
	)
	return FrameDisplay.create(
		grid_entry.instance_id,
		frame_cells,
		bonus_cells,
		fill_format % [status.filled_count, status.total_count],
		status.is_complete,
		false,
		true,
		type_color
	)


## Wohin würde das Item gelegt, wenn man den Zeiger jetzt losließe: das Verschieben (Eingabe der
## Domain) und die Zellen, die es belegen würde. Steht der Zeiger auf einer Tasche, würde das Item
## hineingelegt, steht er auf einem Stapel desselben Materials, würden sie zusammengelegt; dann sind
## die Zielzellen die des Items unter dem Zeiger.
func _build_drop(at_position: Vector2, drag_data: GridDragData) -> _Drop:
	var item_under_pointer := _find_view_under(at_position, drag_data)
	if item_under_pointer != null:
		return _build_container_drop(item_under_pointer)
	var shape_cells := _get_shape_cells(drag_data.item_id)
	var rotated_cells := ShapeUtil.transform_cells(
		shape_cells, drag_data.rotation_quarter_turns, drag_data.is_mirrored
	)
	var grid_position := GridGeometry.pointer_to_grid_position(
		at_position,
		_get_origin(),
		float(ui_config.cell_size_px),
		GridGeometry.get_shape_bounds(rotated_cells)
	)
	var placement := GridPlacement.create(
		grid_position.x, grid_position.y, drag_data.rotation_quarter_turns, drag_data.is_mirrored
	)

	var drop := _Drop.new()
	if bag_instance_id.is_empty():
		drop.move = GridMove.create(drag_data.instance_id, grid_name, placement)
	else:
		drop.move = GridMove.create_in_bag(drag_data.instance_id, bag_instance_id, placement)
	drop.cells = InventoryGrid.get_occupied_cells(shape_cells, placement)
	drop.bonus_cells = InventoryGrid.get_bonus_cells(
		shape_cells, _get_bonus_shape_cells(drag_data.item_id), placement
	)
	# Ein Rahmen belegt nur seine Fläche (überall, Daniel 23.11.2026): Die Vorschau zeigt sie.
	if not drop.bonus_cells.is_empty():
		drop.cells = drop.bonus_cells
	return drop


## Das Item unter dem Zeiger, auf das das gezogene Item gelegt würde (eine Tasche oder ein Stapel
## desselben Materials); null, wenn der Zeiger auf einem freien Feld oder auf einem anderen Item
## steht, das nur im Weg wäre.
func _find_view_under(at_position: Vector2, drag_data: GridDragData) -> GridItemView:
	var cell_edge := float(ui_config.cell_size_px)
	var pointer_cell := Vector2i(
		floori((at_position.x - _get_origin().x) / cell_edge),
		floori((at_position.y - _get_origin().y) / cell_edge)
	)
	for view in get_item_views():
		var view_origin := Vector2i(((view.position - _get_origin()) / cell_edge).round())
		if view.instance_id == drag_data.instance_id:
			continue
		if not view.get_cells().has(pointer_cell - view_origin):
			continue
		if _is_container_view(view) or _is_same_stack(view, drag_data):
			return view
	return null


func _is_container_view(view: GridItemView) -> bool:
	return ItemCategory.is_container_kind(ItemCategory.of(view.get_item()))


func _is_same_stack(view: GridItemView, drag_data: GridDragData) -> bool:
	return view.get_item() is StackableItemDef and view.get_item().id == drag_data.item_id


## Das Ablegen auf ein Item: Hineinlegen in eine Tasche oder Zusammenlegen von Stapeln. Die
## Zielzellen sind die Zellen des Items unter dem Zeiger.
func _build_container_drop(target_view: GridItemView) -> _Drop:
	var drop := _Drop.new()
	drop.kind = DropKind.TRANSFER if _is_container_view(target_view) else DropKind.MERGE
	drop.target_instance_id = target_view.instance_id
	var view_origin := Vector2i(
		((target_view.position - _get_origin()) / float(ui_config.cell_size_px)).round()
	)
	for cell in target_view.get_cells():
		drop.cells.append(cell + view_origin)
	return drop


## Die Zellen der Form dieses Items; leer, wenn es keine Form hat (die Domain lehnt das Verschieben
## dann mit GRID_UNKNOWN_ITEM ab).
func _get_shape_cells(item_id: String) -> Array[Vector2i]:
	var item := GameState.game_content.get_item(item_id)
	if item == null or item.get_shape() == null:
		var no_cells: Array[Vector2i] = []
		return no_cells
	return item.get_shape().get_cells()


## Die Bonusfelder der Form dieses Items; leer, wenn es kein Rahmen ist.
func _get_bonus_shape_cells(item_id: String) -> Array[Vector2i]:
	var item := GameState.game_content.get_item(item_id) as GridEquipmentItemDef
	if item == null or item.shape == null:
		var no_cells: Array[Vector2i] = []
		return no_cells
	return item.shape.get_bonus_cells()


## Zeigt die Zielzellen in der Farbe der Antwort der Domain und gibt die Antwort zurück.
func _update_preview(drag_data: GridDragData, at_position: Vector2) -> bool:
	var drop := _build_drop(at_position, drag_data)
	var verdict := _check_drop(drop, drag_data)
	_is_preview_valid = verdict.is_ok
	if verdict.code == ErrorCodes.GRID_RELIC_ONLY_MINTED:
		move_rejected.emit(verdict.message)
	var preview_color := ui_config.preview_invalid_color
	if _is_preview_valid:
		preview_color = ui_config.preview_valid_color
		if drop.kind != DropKind.MOVE:
			preview_color = ui_config.preview_transfer_color
	_preview_layer.show_cells(_keep_cells_inside_grid(drop.cells), preview_color)
	_update_frame_highlight(drop)
	return _is_preview_valid


## Fragt die Domain, ob das Ablegen gültig wäre.
func _check_drop(drop: _Drop, drag_data: GridDragData) -> Outcome:
	match drop.kind:
		DropKind.TRANSFER:
			return GameState.check_item_transfer(drag_data.instance_id, drop.target_instance_id)
		DropKind.MERGE:
			return GameState.check_stack_merge(drag_data.instance_id, drop.target_instance_id)
	return GameState.check_grid_move(drop.move)


## Beim Ziehen eines Items leuchten die Bonusfelder, auf denen es KOMPLETT läge (nur wenn es dort
## passt, nur im aktiven Raster); einen Rahmen zeigt schon die Vorschau als Fläche.
func _update_frame_highlight(drop: _Drop) -> void:
	_frame_layer.clear_highlight()
	if drop.kind != DropKind.MOVE:
		return
	if not CharacterStats.is_jewelcrafting_enabled(GameState.game_content):
		return
	# Bei einem Rahmen zeigt schon die Vorschau die Fläche, eine zweite Tönung braucht es nicht.
	if not drop.bonus_cells.is_empty():
		return
	if not _is_preview_valid or grid_name != GridLayouts.GridName.ACTIVE:
		return
	for frame_display in _frame_displays:
		if frame_display.contains_all_in_bonus_cells(drop.cells):
			_frame_layer.show_highlight(drop.cells, frame_ui_config.item_fits_color)
			return


func _keep_cells_inside_grid(cells: Array[Vector2i]) -> Array[Vector2i]:
	var grid_size := _get_grid_size()
	var cells_inside: Array[Vector2i] = []
	for cell in cells:
		if cell.x >= 0 and cell.y >= 0 and cell.x < grid_size.x and cell.y < grid_size.y:
			cells_inside.append(cell)
	return cells_inside


func _track_drag(drag_data: GridDragData, at_position: Vector2) -> void:
	_last_drop_position = at_position
	if _tracked_drag_data == drag_data:
		return
	_untrack_drag()
	_tracked_drag_data = drag_data
	drag_data.rotation_changed.connect(_on_drag_rotation_changed)


func _untrack_drag() -> void:
	if _tracked_drag_data == null:
		return
	if _tracked_drag_data.rotation_changed.is_connected(_on_drag_rotation_changed):
		_tracked_drag_data.rotation_changed.disconnect(_on_drag_rotation_changed)
	_tracked_drag_data = null


func _is_pointer_over_grid() -> bool:
	return get_global_rect().has_point(get_global_mouse_position())


func _on_drag_rotation_changed() -> void:
	if _tracked_drag_data == null:
		return
	_update_preview(_tracked_drag_data, _last_drop_position)
	_ask_the_engine_again.call_deferred()


## Godot merkt sich beim Ziehen, was `_can_drop_data` bei der letzten Mausbewegung geantwortet hat,
## und fragt beim Loslassen nicht noch einmal: Wer mit R dreht, ohne die Maus zu bewegen, sähe die
## Vorschau grün werden, und das Loslassen würde trotzdem mit der alten Antwort ("passt nicht")
## verworfen. Eine Mausbewegung ohne Weg an der Stelle des Zeigers lässt Godot neu fragen. Nur
## während eines echten Ziehens (ohne es gibt es nichts zu fragen).
func _ask_the_engine_again() -> void:
	var viewport := get_viewport()
	if viewport == null or not viewport.gui_is_dragging():
		return

	var motion_in_place := InputEventMouseMotion.new()
	motion_in_place.position = viewport.get_mouse_position()
	motion_in_place.global_position = motion_in_place.position
	motion_in_place.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(motion_in_place, true)


## Rechtsklick: eine Tasche oder Station öffnet sich, Ausrüstung (und ein Relikt, zum Zerstören)
## wird fürs Verbessern gewählt, alles andere (Material) tut nichts.
func _on_item_selected(instance_id: String) -> void:
	if _is_container(instance_id):
		bag_open_requested.emit(instance_id)
		return
	var grid_entry := GameState.save_data.holdings.find_entry(instance_id)
	if grid_entry == null:
		return
	var item := GameState.game_content.get_item(grid_entry.item_id)
	if item is GridEquipmentItemDef or item is RelicItemDef:
		item_selected.emit(instance_id)


## Doppelklick öffnet eine Tasche.
func _on_item_activated(instance_id: String) -> void:
	if _is_container(instance_id):
		bag_open_requested.emit(instance_id)


func _on_quick_move_requested(instance_id: String) -> void:
	quick_move_requested.emit(instance_id)


## Ist die Instanz eine Tasche oder Station (kein Wählen, sondern Öffnen)?
func _is_container(instance_id: String) -> bool:
	var grid_entry := GameState.save_data.holdings.find_entry(instance_id)
	if grid_entry == null:
		return false
	var item := GameState.game_content.get_item(grid_entry.item_id)
	return item != null and ItemCategory.is_container_kind(ItemCategory.of(item))


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


## Ein Ziel des Ziehens: das Verschieben und die Zellen, die das Item dort belegen würde.
class _Drop:
	extends RefCounted

	var kind: DropKind = DropKind.MOVE
	## Das Verschieben (nur bei `MOVE`).
	var move: GridMove
	## Die Instanz, in die oder auf die abgelegt wird (bei `TRANSFER` und `MERGE`).
	var target_instance_id: String
	var cells: Array[Vector2i]
	## Bonusfelder, wenn das gezogene Item ein Rahmen ist; sonst leer.
	var bonus_cells: Array[Vector2i]
