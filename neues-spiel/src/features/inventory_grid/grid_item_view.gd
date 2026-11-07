class_name GridItemView
extends Control
## Ein Item im Raster (`GridItem` in GridBoard.tsx in TheIdle): Es belegt seine Zellen (gedreht),
## zeigt sein Symbol in der obersten linken Zelle und, ab Stufe 1, die Marke "+N". Es färbt sich
## beim Überfahren und, wenn es per Rechtsklick gewählt ist (alle Zellen des Items); beim Ziehen
## bleibt es blass an seinem Platz. Farben und Maße stehen in der `InventoryGridUiConfig`
## (Beschluss 40), nie hier.
##
## Bedienung mit Godots Bordmitteln (Regel 10):
## - `_has_point`: Nur die Zellen der Form reagieren (eine L-Form hat eine leere Ecke), nicht das
##   ganze Rechteck.
## - `_get_drag_data`: Der Start des Ziehens liefert `GridDragData`; das Raster darunter entscheidet
##   mit `_can_drop_data` und `_drop_data`. Der Mausfilter ist `PASS`, damit diese Fragen bis zum
##   Raster durchgereicht werden.
## - Action `rotate_item` (Beschluss 38): Nur während des Ziehens (`_input` ist sonst aus) dreht
##   sie die Daten des Ziehens. Ein Klick ohne Ziehen dreht nichts (Beschluss 11). Ebenso spiegelt
##   `mirror_item`, wenn `is_mirror_allowed` gesetzt ist.
## - Action `select_item` (Beschluss 39): Der Rechtsklick meldet `selected`.
## - `_make_custom_tooltip`: der Infokasten mit Name und Werten inklusive Upgrade-Bonus.
##
## Der Baustein kennt den `GameState` nicht: Das Raster gibt ihm Eintrag, Item, Werte und Stufe und
## setzt seine Lage (`position`); er rechnet nichts, die Entscheidung über das Ablegen trifft die
## Domain (`plan_grid_move`).

## Der Spieler hat dieses Item per Rechtsklick gewählt (fürs Verbessern).
signal selected(instance_id: String)

## Farben und Maße des Rasters.
@export var ui_config: InventoryGridUiConfig
## Der Infokasten (`ItemTooltip`), den `_make_custom_tooltip` einsetzt.
@export var tooltip_scene: PackedScene
## Das Symbol am Mauszeiger beim Ziehen (`ItemIcon`).
@export var drag_icon_scene: PackedScene
## Darf das Item beim Ziehen gespiegelt werden (`InventoryGridConfig.allow_mirror`)? Das Raster
## setzt es, die Ansicht kennt die Config nicht.
@export var is_mirror_allowed: bool = true

## Hintergrund der Zellen dieses Items, wenn es nicht überfahren wird (Rahmen: ihre Rahmenfarbe);
## durchsichtig (Alpha 0) = der normale Hintergrund. Das Raster setzt es vor `show_entry`.
var tile_tint: Color = Color.TRANSPARENT
## Zusätzliche Zeilen im Infokasten (Rahmen und Items im Rahmen); das Raster setzt sie.
var extra_tooltip_lines: Array[String] = []
## Die Qualität des Items (Randfarbe, Name und Zeilen im Infokasten); null = Normal. Das Raster
## setzt sie vor `show_entry`.
var quality_look: QualityLook = null

## Instanz-ID des Items im Raster (siehe `GridItemEntry.instance_id`).
var instance_id: String = ""
## Das Raster, in dem das Item liegt.
var grid_name: GridLayouts.GridName = GridLayouts.GridName.ACTIVE

var _item: GridEquipmentItemDef = null
var _item_stats: StatBlock = null
var _upgrade_level: int = 0
var _rotation_quarter_turns: int = 0
var _is_mirrored: bool = false
## Die Zellen der gedrehten Form relativ zur oberen linken Ecke des Items.
var _cells: Array[Vector2i] = []
var _is_hovered: bool = false
var _is_selected: bool = false
## Irgendein Item wird gerade gezogen (Godot schickt `NOTIFICATION_DRAG_BEGIN` an alle Knoten).
var _is_drag_active: bool = false
## Die Daten des Ziehens, solange dieses Item gezogen wird; sonst null.
var _drag_data: GridDragData = null

@onready var _icon: ItemIcon = %Icon
@onready var _badge: Label = %UpgradeBadge


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	# `_input` ist nur während des Ziehens an (die Drehung), die Datei-Funktion schaltet es ein.
	set_process_input(false)
	_badge.add_theme_font_size_override(&"font_size", ui_config.upgrade_badge_font_size_px)
	_badge.add_theme_color_override(&"font_color", ui_config.upgrade_badge_color)
	_badge.add_theme_color_override(&"font_outline_color", ui_config.upgrade_badge_outline_color)
	_badge.add_theme_constant_override(&"outline_size", ui_config.upgrade_badge_outline_px)
	_layout()


## Zeigt dieses Item: seine Zellen (gedreht, wie der Eintrag es sagt), die Größe, das Symbol und
## die Marke. `item_stats` sind die Werte mit dem Upgrade-Bonus (für den Tooltip). Die Lage im
## Raster (`position`) setzt der Aufrufer.
func show_entry(
	grid_entry: GridItemEntry,
	from_grid: GridLayouts.GridName,
	item: GridEquipmentItemDef,
	item_stats: StatBlock,
	upgrade_level: int
) -> void:
	instance_id = grid_entry.instance_id
	grid_name = from_grid
	_item = item
	_item_stats = item_stats
	_upgrade_level = upgrade_level
	_rotation_quarter_turns = grid_entry.rotation_quarter_turns
	_is_mirrored = grid_entry.is_mirrored
	_cells = ShapeUtil.transform_cells(
		item.shape.get_cells(), _rotation_quarter_turns, _is_mirrored
	)
	# Ohne Text zeigt Godot keinen Tooltip; `_make_custom_tooltip` ersetzt den Inhalt.
	tooltip_text = item.display_name
	size = Vector2(GridGeometry.get_shape_bounds(_cells)) * float(ui_config.cell_size_px)
	if is_node_ready():
		_layout()
	queue_redraw()


## Markiert das Item als gewählt (Rahmen aller Zellen) oder hebt die Markierung auf.
func set_selected(is_selected: bool) -> void:
	_is_selected = is_selected
	queue_redraw()


func is_selected() -> bool:
	return _is_selected


## Steht der Zeiger auf dem Item? Beim Ziehen (irgendeines Items) nie.
func is_hovered() -> bool:
	return _is_hovered


## Wird dieses Item gerade gezogen?
func is_being_dragged() -> bool:
	return _drag_data != null


## Hintergrund der Zellen: beim Überfahren der Hover-Hintergrund.
func get_tile_background() -> Color:
	if _is_hovered:
		return ui_config.hover_background
	if tile_tint.a > 0.0:
		return tile_tint
	return ui_config.tile_background


## Rahmen der Zellen: gewählt vor überfahren vor der Farbe der Qualität vor Ruhe.
func get_tile_border_color() -> Color:
	if _is_selected:
		return ui_config.selected_border_color
	if _is_hovered:
		return ui_config.hover_border_color
	if quality_look != null:
		return quality_look.color
	return ui_config.tile_border_color


## Das Rechteck, dessen Linie der Rahmen einer Zelle ist: Der Strich liegt innerhalb der Zelle
## (`box-sizing: border-box`), also um die halbe Breite nach innen verschoben, damit er genau die
## äußeren Pixelreihen füllt.
static func get_border_rect(cell_rect: Rect2, border_width_px: int) -> Rect2:
	return cell_rect.grow(-border_width_px / 2.0)


func _draw() -> void:
	var border_width_px := get_border_width_px()
	var background_color := get_tile_background()
	var border_color := get_tile_border_color()
	var cell_edge := float(ui_config.cell_size_px)
	for cell in _cells:
		var cell_rect := Rect2(Vector2(cell) * cell_edge, Vector2(cell_edge, cell_edge))
		draw_rect(cell_rect, background_color)
		if border_width_px > 0:
			draw_rect(
				get_border_rect(cell_rect, border_width_px),
				border_color,
				false,
				float(border_width_px)
			)
		if quality_look != null and quality_look.is_artwork:
			_draw_artwork_glow(cell_rect, border_width_px, border_color)


## Randstärke: die der Qualität, sonst die normale.
func get_border_width_px() -> int:
	if quality_look != null:
		return quality_look.border_width_px
	return ui_config.tile_border_width_px


## Der Glanz eines Kunstwerks: ein zweiter, durchsichtiger Rand innen an der Zelle.
func _draw_artwork_glow(cell_rect: Rect2, border_width_px: int, border_color: Color) -> void:
	var glow_color := border_color
	glow_color.a = quality_look.glow_alpha
	var glow_width_px := float(border_width_px) * 2.0
	draw_rect(
		get_border_rect(cell_rect.grow(-float(border_width_px)), int(glow_width_px)),
		glow_color,
		false,
		glow_width_px
	)


## Nur die Zellen der Form gehören zum Item.
func _has_point(point: Vector2) -> bool:
	var cell_edge := float(ui_config.cell_size_px)
	return _cells.has(Vector2i(floori(point.x / cell_edge), floori(point.y / cell_edge)))


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"select_item"):
		selected.emit(instance_id)
		accept_event()


## Der Start des Ziehens. Das Item bleibt blass an seinem Platz, am Zeiger hängt sein Symbol, und
## solange es gezogen wird, dreht die Action `rotate_item` die Daten des Ziehens.
func _get_drag_data(_at_position: Vector2) -> Variant:
	_drag_data = GridDragData.create(
		instance_id, _item.id, grid_name, _rotation_quarter_turns, _is_mirrored
	)
	set_process_input(true)
	modulate.a = ui_config.dragged_opacity
	# `set_drag_preview` gibt es nur während eines echten Ziehens (sonst ein Engine-Fehler).
	if get_viewport().gui_is_dragging():
		_start_drag_preview()
	return _drag_data


func _input(event: InputEvent) -> void:
	if _drag_data == null:
		return
	if event.is_action_pressed(&"rotate_item"):
		_drag_data.rotate_clockwise()
		get_viewport().set_input_as_handled()
	elif is_mirror_allowed and event.is_action_pressed(&"mirror_item"):
		_drag_data.mirror()
		get_viewport().set_input_as_handled()


## Der Infokasten: Name und Werte inklusive Upgrade-Bonus (`ItemTooltip`). Godot gibt ihn nach dem
## Anzeigen frei, jeder Aufruf baut einen neuen.
func _make_custom_tooltip(_for_text: String) -> Object:
	var tooltip := tooltip_scene.instantiate() as ItemTooltip
	tooltip.show_item(_item, _item_stats, _upgrade_level, extra_tooltip_lines, quality_look)
	return tooltip


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_is_drag_active = true
		_is_hovered = false
		queue_redraw()
	elif what == NOTIFICATION_DRAG_END:
		_end_drag()


## Ordnet Symbol und Marke in der obersten linken Zelle an.
func _layout() -> void:
	if _item == null:
		return

	var cell_edge := float(ui_config.cell_size_px)
	var cell_extent := Vector2(cell_edge, cell_edge)
	var icon_cell_origin := Vector2(_find_icon_cell()) * cell_edge

	_icon.set_icon_size(ui_config.cell_icon_size_px)
	_icon.size = Vector2(ui_config.cell_icon_size_px, ui_config.cell_icon_size_px)
	_icon.position = icon_cell_origin + (cell_extent - _icon.size) / 2.0
	_icon.show_item(_item, true)

	_badge.visible = _upgrade_level > 0
	_badge.text = "+%d" % _upgrade_level
	_badge.reset_size()
	var badge_inset := Vector2(ui_config.upgrade_badge_inset_px, ui_config.upgrade_badge_inset_px)
	_badge.position = icon_cell_origin + cell_extent - _badge.size - badge_inset


## Die oberste Zeile, darin die linkeste Zelle: Dort steht das Symbol (die Referenz nimmt dieselbe
## Zelle für das Emoji).
func _find_icon_cell() -> Vector2i:
	var icon_cell := _cells[0]
	for cell in _cells:
		if cell.y < icon_cell.y or (cell.y == icon_cell.y and cell.x < icon_cell.x):
			icon_cell = cell
	return icon_cell


## Das Symbol am Zeiger, in der Mitte des Zeigers (wie `translate(-50%, -50%)` der Referenz). Godot
## hängt die Vorschau ein, solange gezogen wird.
func _start_drag_preview() -> void:
	var preview_root := Control.new()
	var drag_icon := drag_icon_scene.instantiate() as ItemIcon
	preview_root.add_child(drag_icon)
	set_drag_preview(preview_root)

	drag_icon.set_icon_size(ui_config.drag_icon_size_px)
	drag_icon.position = -Vector2(ui_config.drag_icon_size_px, ui_config.drag_icon_size_px) / 2.0
	drag_icon.show_item(_item, true)


func _end_drag() -> void:
	_is_drag_active = false
	_drag_data = null
	set_process_input(false)
	modulate.a = 1.0
	queue_redraw()


func _on_mouse_entered() -> void:
	if _is_drag_active:
		return
	_is_hovered = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_is_hovered = false
	queue_redraw()
