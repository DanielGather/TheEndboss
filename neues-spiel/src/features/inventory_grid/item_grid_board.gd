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

## Welches Raster dieses ist (aktiv oder Lager).
@export var grid_name: GridLayouts.GridName = GridLayouts.GridName.ACTIVE
## Farben und Maße des Rasters.
@export var ui_config: InventoryGridUiConfig
## Ein Item im Raster (`GridItemView`).
@export var item_view_scene: PackedScene
## Farben, Maße und Texte der Rahmen (Juwelier): Bonusfelder, Füllstand, Leuchten, Vorschau.
@export var frame_ui_config: FrameUiConfig

var _selected_instance_id: String = ""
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
	refresh()


func _exit_tree() -> void:
	_untrack_drag()


## Liest den `GameState` und baut die Items dieses Rasters neu. Vor dem Laden bleibt das Raster
## leer.
func refresh() -> void:
	_update_size()
	for old_view in _items.get_children():
		# Sofort freigeben: Nach `remove_child` kennt Godot das Item nicht mehr (Maus, Fokus,
		# Tooltip), und ein Aufruf aus einem Item heraus löst nie ein `refresh()` aus.
		_items.remove_child(old_view)
		old_view.free()
	_frame_result = FrameBonusResult.new()
	_frame_displays = []
	_frame_items = {}
	_frame_layer.show_frames(_frame_displays)
	if not GameState.has_game():
		return

	var game_content := GameState.game_content
	var entries := _get_entries()
	# Rahmen wirken nur im aktiven Raster; ohne das Feature Juwelier zeigt das Raster keinen.
	if grid_name == GridLayouts.GridName.ACTIVE:
		_frame_result = CharacterStats.compute_frame_bonus(entries, game_content)
	var is_jewelcrafting_on := CharacterStats.is_jewelcrafting_enabled(game_content)
	for grid_entry in entries:
		var item := game_content.get_item(grid_entry.item_id) as GridEquipmentItemDef
		if is_jewelcrafting_on and item != null and item.shape != null and item.frame != null:
			_frame_items[grid_entry.instance_id] = item
	for grid_entry in entries:
		var item := game_content.get_item(grid_entry.item_id) as GridEquipmentItemDef
		# Ein Item ohne Form meldet `GameContent.validate()`; hier gibt es nichts zu zeigen.
		if item == null or item.shape == null:
			continue
		_add_item_view(grid_entry, item)
		if _frame_items.has(grid_entry.instance_id):
			_frame_displays.append(_build_frame_display(grid_entry, item))
	_frame_layer.show_frames(_frame_displays)


## Markiert das Item mit dieser Instanz-ID als gewählt; eine leere ID oder eine, die nicht in diesem
## Raster liegt, markiert nichts. Die Wahl bleibt über ein `refresh()` erhalten.
func set_selected_instance_id(instance_id: String) -> void:
	_selected_instance_id = instance_id
	for view in _items.get_children():
		(view as GridItemView).set_selected(
			not instance_id.is_empty() and view.instance_id == instance_id
		)


## Die Farbe des Rahmens: grün beim aktiven Raster (dessen Items zählen), sonst die normale.
func get_border_color() -> Color:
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
	var outcome := GameState.move_grid_item(drop.move)
	if not outcome.is_ok:
		AudioService.play(SoundEvent.Id.UI_DENY)
		move_rejected.emit(outcome.message)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)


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


func _get_grid_size() -> Vector2i:
	if GameState.game_content == null:
		return Vector2i.ZERO
	return GameState.game_content.inventory_grid_config.get_grid_size(grid_name)


## Das Raster ist so groß wie seine Zellen plus Rahmen: ein Container kann es nicht kleiner machen.
func _update_size() -> void:
	var border := float(ui_config.grid_border_width_px)
	custom_minimum_size = (
		Vector2(_get_grid_size()) * float(ui_config.cell_size_px)
		+ Vector2(2.0 * border, 2.0 * border)
	)
	queue_redraw()


func _get_entries() -> Array[GridItemEntry]:
	var layouts := GridLayouts.create(
		GameState.save_data.active_grid, GameState.save_data.storage_grid
	)
	return layouts.get_grid(grid_name)


func _add_item_view(grid_entry: GridItemEntry, item: GridEquipmentItemDef) -> void:
	var upgrade_level := ItemUpgrade.get_item_upgrade_level(
		GameState.save_data.item_upgrades, grid_entry.instance_id
	)
	var quality_tier := ItemQuality.get_tier(
		GameState.save_data.item_qualities, grid_entry.instance_id
	)
	var item_stats := CharacterStats.compute_item_stats(
		item.id,
		upgrade_level,
		GameState.game_content,
		_frame_result.get_item_multiplier(grid_entry.instance_id),
		GameState.game_content.quality_config.get_stat_factor(quality_tier)
	)

	var view := item_view_scene.instantiate() as GridItemView
	view.is_mirror_allowed = GameState.game_content.inventory_grid_config.allow_mirror
	_set_frame_look(view, grid_entry, item)
	view.quality_look = QualityLook.create(
		item,
		quality_tier,
		GameState.save_data.item_artwork_effects.get(grid_entry.instance_id, ""),
		GameState.game_content
	)
	_items.add_child(view)
	view.show_entry(grid_entry, grid_name, item, item_stats, upgrade_level)
	view.position = (
		_get_origin() + Vector2(grid_entry.get_position()) * float(ui_config.cell_size_px)
	)
	view.set_selected(grid_entry.instance_id == _selected_instance_id)
	view.selected.connect(_on_item_selected)


## Rahmenfarbe und Zusatzzeilen des Infokastens: für einen Rahmen seine Boni und der Stand, für ein
## Item im Rahmen der Rahmenbonus.
func _set_frame_look(
	view: GridItemView, grid_entry: GridItemEntry, item: GridEquipmentItemDef
) -> void:
	if not CharacterStats.is_jewelcrafting_enabled(GameState.game_content):
		return
	if item.frame != null:
		view.tile_tint = _dim_if_in_storage(frame_ui_config.frame_color)
		var status: FrameStatus = _frame_result.frame_statuses.get(grid_entry.instance_id, null)
		view.extra_tooltip_lines = FrameTooltipLines.for_frame(
			item.frame, item.shape, status, frame_ui_config
		)
		return

	var frame_instance_id: String = _frame_result.frame_of_item.get(grid_entry.instance_id, "")
	if frame_instance_id.is_empty() or not _frame_items.has(frame_instance_id):
		return
	var frame_status := _frame_result.frame_statuses[frame_instance_id]
	view.extra_tooltip_lines = FrameTooltipLines.for_item_in_frame(
		_frame_items[frame_instance_id].display_name,
		_frame_result.get_item_multiplier(grid_entry.instance_id),
		frame_status.is_complete,
		frame_ui_config
	)


func _dim_if_in_storage(color: Color) -> Color:
	var shown_color := color
	if grid_name == GridLayouts.GridName.STORAGE:
		shown_color.a *= frame_ui_config.storage_dim_factor
	return shown_color


## Der Rahmen mit seinen Feldern im Raster; im aktiven Raster mit Füllstand, im Lager gedämpft und
## ohne.
func _build_frame_display(grid_entry: GridItemEntry, item: GridEquipmentItemDef) -> FrameDisplay:
	var placement := grid_entry.get_placement()
	var frame_shape := item.shape.get_cells()
	var frame_cells := InventoryGrid.get_occupied_cells(frame_shape, placement)
	var bonus_cells := InventoryGrid.get_bonus_cells(
		frame_shape, item.shape.get_bonus_cells(), placement
	)
	var status: FrameStatus = _frame_result.frame_statuses.get(grid_entry.instance_id, null)
	if status == null:
		return FrameDisplay.create(
			grid_entry.instance_id, frame_cells, bonus_cells, "", false, true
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
		false
	)


## Wohin würde das Item gelegt, wenn man den Zeiger jetzt losließe: das Verschieben (Eingabe der
## Domain) und die Zellen, die es belegen würde.
func _build_drop(at_position: Vector2, drag_data: GridDragData) -> _Drop:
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
	drop.move = GridMove.create(drag_data.instance_id, grid_name, placement)
	drop.cells = InventoryGrid.get_occupied_cells(shape_cells, placement)
	drop.bonus_cells = InventoryGrid.get_bonus_cells(
		shape_cells, _get_bonus_shape_cells(drag_data.item_id), placement
	)
	return drop


## Die Zellen der Form dieses Items; leer, wenn es keine Ausrüstung mit Form ist (die Domain lehnt
## das Verschieben dann mit GRID_UNKNOWN_ITEM ab).
func _get_shape_cells(item_id: String) -> Array[Vector2i]:
	var item := GameState.game_content.get_item(item_id) as GridEquipmentItemDef
	if item == null or item.shape == null:
		var no_cells: Array[Vector2i] = []
		return no_cells
	return item.shape.get_cells()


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
	_is_preview_valid = GameState.check_grid_move(drop.move).is_ok
	var preview_color := (
		ui_config.preview_valid_color if _is_preview_valid else ui_config.preview_invalid_color
	)
	_preview_layer.show_cells(_keep_cells_inside_grid(drop.cells), preview_color)
	_update_frame_highlight(drop)
	return _is_preview_valid


## Beim Ziehen eines Rahmens leuchten seine Bonusfelder an der Zielstelle; beim Ziehen eines Items
## die Bonusfelder, auf denen es KOMPLETT läge (nur wenn es dort passt, nur im aktiven Raster).
func _update_frame_highlight(drop: _Drop) -> void:
	_frame_layer.clear_highlight()
	if not CharacterStats.is_jewelcrafting_enabled(GameState.game_content):
		return
	if not drop.bonus_cells.is_empty():
		_frame_layer.show_highlight(
			_keep_cells_inside_grid(drop.bonus_cells), frame_ui_config.frame_bonus_preview_color
		)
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


func _on_item_selected(instance_id: String) -> void:
	item_selected.emit(instance_id)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


## Ein Ziel des Ziehens: das Verschieben und die Zellen, die das Item dort belegen würde.
class _Drop:
	extends RefCounted

	var move: GridMove
	var cells: Array[Vector2i]
	## Bonusfelder, wenn das gezogene Item ein Rahmen ist; sonst leer.
	var bonus_cells: Array[Vector2i]
