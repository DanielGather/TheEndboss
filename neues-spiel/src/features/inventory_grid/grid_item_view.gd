class_name GridItemView
extends Control
## Ein Item im Raster (`GridItem` in GridBoard.tsx in TheIdle): Es belegt seine Zellen (gedreht),
## zeigt sein Symbol in der obersten linken Zelle. Es färbt sich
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
## - `_make_custom_tooltip`: der Infokasten mit Name und Werten.
##
## Ein Rahmen liegt als Umrandung (`show_as_outline`, PRD_Rahmen_Umrandung 4, seit 23.11.2026 in
## jedem Raster): Er zeichnet dann nichts (Linie und Griff zeichnet die `FrameBonusLayer`), und nur
## sein Griff nimmt die Maus an, außerhalb des aktiven Rasters auch seine Fläche; alles oben gilt
## dann dafür.
##
## Der Baustein kennt den `GameState` nicht: Das Raster gibt ihm Eintrag, Item, Werte und Stufe und
## setzt seine Lage (`position`); er rechnet nichts, die Entscheidung über das Ablegen trifft die
## Domain (`plan_grid_move`).

## Der Spieler hat dieses Item per Rechtsklick gewählt (fürs Detail-Fenster).
signal selected(instance_id: String)
## Der Spieler hat dieses Item doppelt angeklickt (eine Tasche öffnet sich).
signal activated(instance_id: String)
## Der Spieler hat dieses Item mit Shift angeklickt (schnell verschieben).
signal quick_move_requested(instance_id: String)

## Farben und Maße des Rasters.
@export var ui_config: InventoryGridUiConfig
## Der Infokasten (`ItemTooltip`), den `_make_custom_tooltip` einsetzt.
@export var tooltip_scene: PackedScene
## Das Symbol am Mauszeiger beim Ziehen (`ItemIcon`).
@export var drag_icon_scene: PackedScene
## Darf das Item beim Ziehen gespiegelt werden (`InventoryGridConfig.allow_mirror`)? Das Raster
## setzt es, die Ansicht kennt die Config nicht.
@export var is_mirror_allowed: bool = true
## Zeigt das Item seinen Schriftzug und seine Farbe (Feature-Flag `inventory_labels`)? Aus = wie
## bisher das Symbol. Ein Item mit Bild (`ItemIconConfig`, z. B. Erz und Barren) zeigt auch mit
## dem Flag sein Bild; der Name steht dann im Infokasten. Das Raster setzt es vor `show_entry`.
@export var show_label: bool = false
## Marke oben links (bei einer Tasche "▦ 5×4", die Innengröße); leer = keine. Das Raster setzt sie
## vor `show_entry`.
@export var marker_text: String = ""
## Trägt das Item ein diagonales Streifenmuster (Taschen und Stationen)? Das Raster setzt es vor
## `show_entry`.
@export var has_stripes: bool = false

## Hintergrund der Zellen dieses Items, wenn es nicht überfahren wird (Rahmen: ihre Rahmenfarbe);
## durchsichtig (Alpha 0) = der normale Hintergrund. Das Raster setzt es vor `show_entry`.
var tile_tint: Color = Color.TRANSPARENT
## Zusätzliche Zeilen im Infokasten (Rahmen und Items im Rahmen); das Raster setzt sie.
var extra_tooltip_lines: Array[String] = []
## Eine abgesetzte Zeile im Infokasten in eigener Farbe (die Eigenschaft eines Stabs in seiner
## Akzentfarbe); leer = keine.
var accent_tooltip_line: String = ""
var accent_tooltip_color: Color = Color.WHITE
## Die gewürfelten Werte des Stücks mit Tier und Bereich (`GearAffixLines`); sie ersetzen im
## Infokasten die Werte-Liste. Leer = keine (Stab, Rahmen, alles außer Ausrüstung).
var affix_lines: Array[GearAffixLine] = []
## Die Qualität des Items (Randfarbe, Name und Zeilen im Infokasten); null = Normal. Das Raster
## setzt sie vor `show_entry`.
var quality_look: QualityLook = null
## Je Sockel eine Farbe (`SocketPips.FREE` = frei); leer = keine Sockel (PRD_Sockel_Praegen 5.3).
var socket_colors: PackedColorArray = PackedColorArray()
## Liegen die Punkte groß und mittig am unteren Ende der längsten Reihe der Form statt klein unten
## links (die Runenplätze eines Stabs, übereinander; bei einem gedrehten Stab nebeneinander)? So
## ragen sie auch bei einem ein Feld breiten Stab nicht über das Item hinaus.
var socket_pips_along_shape: bool = false
## Die Sockel, deren Punkt mit dem nächsten verbunden ist (1×2-Relikt, Runenwort am Stab).
var socket_links: PackedInt32Array = PackedInt32Array()
## Je Eintrag in `socket_links` die Farbe der Linie (Runenwort); leer = Farbe des Punkts.
var socket_link_colors: PackedColorArray = PackedColorArray()
## Die Zeilen der Sockel im Infokasten, unter `extra_tooltip_lines`.
var socket_lines: Array[String] = []
## Zeilen im Infokasten, die nur bei gehaltener Alt-Taste erscheinen (Relikte in den Sockeln).
var detail_tooltip_lines: Array[String] = []
## Erste Zeile im Fuß des Infokastens: was das Stück beim Verkaufen bringt; leer = keine.
var sale_line: String = ""
## Farbe von `sale_line` (die Goldfarbe der `SaleUiConfig`).
var sale_color: Color = Color.WHITE
## Bedienhinweise im Fuß des Infokastens („Doppelklick oder Rechtsklick öffnet“).
var hint_tooltip_lines: Array[String] = []
## Der Wert unten rechts statt einer Stückzahl (der gewürfelte Wert eines Relikts); leer = keiner.
var value_text: String = ""
## Der Zusatzbonus einer verderbten Rune (Zeichen im Rahmen, Etappe 9); `null` = keiner. Das Raster
## setzt es vor `show_entry`; den Rahmen bekommt jede verderbte Rune, auch ohne Bonus.
var corrupted_bonus: CorruptionBonusDef = null
## Ist das Stück verderbte Ausrüstung (Item-Umbau Teil 2, Etappe 6)? Dann trägt es denselben Rahmen
## wie eine verderbte Rune, ohne Zeichen. Das Raster setzt es vor `show_entry`.
var is_corrupted_gear: bool = false

## Instanz-ID des Items im Raster (siehe `GridItemEntry.instance_id`).
var instance_id: String = ""
## Das Raster, in dem das Item liegt (bei einem Item in einer Tasche das Lager).
var grid_name: GridLayouts.GridName = GridLayouts.GridName.ACTIVE
## Der Container, in dem das Item liegt (`ContainerIds`); leer = das Raster `grid_name`. Das Raster
## setzt es für Items in einer Tasche.
var container_id: String = ""
## Wie viele Stück der Eintrag hält (Material); bei allem anderen 1.
var stack_count: int = 1

var _item: ItemDef = null
var _item_stats: StatBlock = null
var _rotation_quarter_turns: int = 0
var _is_mirrored: bool = false
## Die Zellen der gedrehten Form relativ zur oberen linken Ecke des Items.
var _cells: Array[Vector2i] = []
var _is_hovered: bool = false
## Wie weit das Aufhellen beim Überfahren gerade ist (0 = Ruhe, 1 = ganz hell); der Tween fährt es.
var _hover_amount: float = 0.0
var _hover_tween: Tween = null
## Die StyleBoxen der Zellen je Kombination aus Außenkanten, einmal gebaut (nicht in jedem
## `_draw()`); `_style_signature` sagt, für welche Farben und Randbreite sie gebaut sind.
var _style_cache: Dictionary[String, StyleBoxFlat] = {}
var _style_signature: String = ""
var _style_background: Color = Color.TRANSPARENT
var _is_selected: bool = false
## Ist das Fenster dieser Tasche offen (grüner Innenrand)?
var _is_open: bool = false
## Irgendein Item wird gerade gezogen (Godot schickt `NOTIFICATION_DRAG_BEGIN` an alle Knoten).
var _is_drag_active: bool = false
## Die Daten des Ziehens, solange dieses Item gezogen wird; sonst null.
var _drag_data: GridDragData = null
## Der gezeichnete Stein eines Relikts (sonst null).
var _gem: RelicGemIcon = null
## Der Rahmen einer verderbten Rune (sonst null).
var _corruption_mark: CorruptedRuneMark = null
## Der Schein eines Unikats über dem Bild; `null`, bis eines gezeigt wird.
var _unique_shine: UniqueShine = null
## Der Griff eines Rahmens als Umrandung (lokal); ohne Fläche = kein Rahmen als Umrandung.
var _outline_handle_rect: Rect2 = Rect2()
## Zellen (lokal), die ein Rahmen als Umrandung außer dem Griff belegt und mit denen er die Maus
## annimmt (außerhalb des aktiven Rasters seine Fläche); leer = nur der Griff.
var _outline_hit_cells: Array[Vector2i] = []

@onready var _icon: ItemIcon = %Icon
@onready var _name_label: Label = %NameLabel
@onready var _count_label: Label = %CountLabel
@onready var _marker_label: Label = %MarkerLabel


func _ready() -> void:
	# Formbilder sind weich gezeichnet (die Pixel-Art-Symbole setzen ihren Filter selbst).
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	# `_input` ist nur während des Ziehens an (die Drehung), die Datei-Funktion schaltet es ein.
	set_process_input(false)
	for extra_label: Label in [_count_label, _marker_label]:
		extra_label.add_theme_color_override(&"font_color", ui_config.label_color)
		extra_label.add_theme_color_override(&"font_shadow_color", ui_config.label_shadow_color)
		extra_label.add_theme_constant_override(
			&"shadow_offset_x", ui_config.label_shadow_offset_px
		)
		extra_label.add_theme_constant_override(
			&"shadow_offset_y", ui_config.label_shadow_offset_px
		)
	_count_label.add_theme_font_size_override(&"font_size", ui_config.count_font_size_px)
	_marker_label.add_theme_font_size_override(&"font_size", ui_config.marker_font_size_px)
	_name_label.add_theme_color_override(&"font_color", ui_config.label_color)
	_name_label.add_theme_color_override(&"font_shadow_color", ui_config.label_shadow_color)
	_name_label.add_theme_constant_override(&"shadow_offset_x", ui_config.label_shadow_offset_px)
	_name_label.add_theme_constant_override(&"shadow_offset_y", ui_config.label_shadow_offset_px)
	_layout()


## Zeigt dieses Item: seine Zellen (gedreht, wie der Eintrag es sagt), die Größe und das Symbol.
## `item_stats` sind die Werte mit Qualität und Rahmenbonus (für den Tooltip). Die Lage im
## Raster (`position`) setzt der Aufrufer.
func show_entry(
	grid_entry: GridItemEntry, from_grid: GridLayouts.GridName, item: ItemDef, item_stats: StatBlock
) -> void:
	instance_id = grid_entry.instance_id
	grid_name = from_grid
	stack_count = grid_entry.count
	_item = item
	_item_stats = item_stats
	_rotation_quarter_turns = grid_entry.rotation_quarter_turns
	_is_mirrored = grid_entry.is_mirrored
	_cells = ShapeUtil.transform_cells(
		item.get_shape().get_cells(), _rotation_quarter_turns, _is_mirrored
	)
	# Ohne Text zeigt Godot keinen Tooltip; `_make_custom_tooltip` ersetzt den Inhalt.
	tooltip_text = item.display_name
	size = Vector2(GridGeometry.get_shape_bounds(_cells)) * float(ui_config.cell_size_px)
	if is_node_ready():
		_layout()
	queue_redraw()


## Zeigt den Rahmen als Umrandung: Er zeichnet nichts und zeigt kein Symbol, nur `handle_rect`
## (lokal) und `hit_cells` (lokal, außerhalb des aktiven Rasters seine Fläche) nehmen die Maus an,
## mit dem Zeiger zum Verschieben.
func show_as_outline(handle_rect: Rect2, hit_cells: Array[Vector2i] = []) -> void:
	_outline_handle_rect = handle_rect
	_outline_hit_cells = hit_cells
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	_hide_parts_for_outline()
	queue_redraw()


## Liegt der Rahmen als Umrandung?
func is_outline() -> bool:
	return _outline_handle_rect.has_area()


func _hide_parts_for_outline() -> void:
	if not is_outline():
		return
	for child in get_children():
		(child as CanvasItem).visible = false


## Markiert das Item als gewählt (Rahmen aller Zellen) oder hebt die Markierung auf.
func set_selected(is_selected: bool) -> void:
	_is_selected = is_selected
	queue_redraw()


## Markiert eine Tasche, deren Fenster offen ist (grüner Innenrand), oder hebt es auf.
func set_open(is_open: bool) -> void:
	_is_open = is_open
	queue_redraw()


func is_open() -> bool:
	return _is_open


## Der Container, in dem das Item liegt (`ContainerIds`).
func get_container_id() -> String:
	if container_id.is_empty():
		return ContainerIds.of_grid(grid_name)
	return container_id


## Die Item-Art (für die Vorschau und den Infokasten).
func get_item() -> ItemDef:
	return _item


## Die Zellen der (gedrehten) Form relativ zur oberen linken Ecke des Items.
func get_cells() -> Array[Vector2i]:
	return _cells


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
		return _get_hover_background()
	return _get_resting_background()


## Hat das Item eine eigene Farbe (Rahmenfarbe oder `ItemDef.color` mit Beschriftung)?
func _has_own_color() -> bool:
	if tile_tint.a > 0.0:
		return true
	return _uses_label() and _item.color.a > 0.0


## Der Hintergrund beim Überfahren: ein Item mit eigener Farbe wird um `hover_lighten` heller, die
## normale Zelle nimmt die Hover-Farbe.
func _get_hover_background() -> Color:
	if _has_own_color():
		return _get_resting_background().lightened(ui_config.hover_lighten)
	return ui_config.hover_background


## Der Hintergrund in Ruhe: die Rahmenfarbe, sonst die Itemfarbe (mit Beschriftung), sonst die
## normale Zellfarbe.
func _get_resting_background() -> Color:
	if tile_tint.a > 0.0:
		return tile_tint
	if _uses_label() and _item.color.a > 0.0:
		return _item.color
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


## Das Item ist EIN Block: Jede Zelle hat eine StyleBox, Rand und Rundung aber nur an den
## Außenkanten der Form, innen gehen die Zellen nahtlos ineinander über (auch L-Formen).
func _draw() -> void:
	if is_outline():
		return
	var border_width_px := get_border_width_px()
	var cell_edge := float(ui_config.cell_size_px)
	var resting_background := _get_resting_background()
	var drawn_background := resting_background.lerp(_get_hover_background(), _hover_amount)
	var border_color := get_tile_border_color()
	_refresh_style_cache(drawn_background, border_color, border_width_px)
	for cell in _cells:
		var open_sides := _get_outer_sides(cell)
		var cell_rect := _get_cell_rect(cell, cell_edge, open_sides)
		draw_style_box(_get_style(open_sides, false), cell_rect)
		if quality_look != null and quality_look.is_artwork:
			draw_style_box(_get_style(open_sides, true), cell_rect.grow(-float(border_width_px)))
		if has_stripes:
			_draw_stripes(cell_rect.grow(-float(border_width_px)))
		if _is_open:
			draw_rect(
				cell_rect.grow(-float(border_width_px)),
				ui_config.open_bag_border_color,
				false,
				float(ui_config.open_bag_border_width_px)
			)
	_draw_shape_image(cell_edge)
	if not socket_colors.is_empty():
		_draw_socket_pips(cell_edge)


## Zeigt das Item sein Bild über die ganze Form (PRD Stäbe/Runen/Passivbaum 8.3)? Ausrüstung, Stäbe
## und Runen mit einem Formbild in der `ItemIconConfig`; als Umrandung nicht.
func shows_shape_image() -> bool:
	return get_shape_image() != null and not is_outline()


## Das Formbild des Items, oder `null`, wenn es keins hat (dann zeigt es sein kleines Symbol).
func get_shape_image() -> Texture2D:
	if _item == null or _icon == null or _icon.config == null:
		return null
	var icon_def := _icon.config.get_icon(_item.icon_ref)
	if icon_def == null or not icon_def.spans_shape:
		return null
	return icon_def.texture


## Wohin das Formbild gezeichnet wird: gedreht und gespiegelt wie das Item (`ShapeUtil`).
func get_shape_image_transform() -> Transform2D:
	return ShapeUtil.build_image_transform(
		GridGeometry.get_shape_bounds(_item.get_shape().get_cells()),
		_rotation_quarter_turns,
		_is_mirrored,
		float(ui_config.cell_size_px)
	)


## Das Bild liegt über der Kachel (Hintergrund und Rand bleiben) und unter Sockel-Punkten und
## Marken; in leeren Zellen der Form ist es durchsichtig.
func _draw_shape_image(cell_edge: float) -> void:
	if not shows_shape_image():
		return
	var bounds := GridGeometry.get_shape_bounds(_item.get_shape().get_cells())
	draw_set_transform_matrix(get_shape_image_transform())
	draw_texture_rect(get_shape_image(), Rect2(Vector2.ZERO, Vector2(bounds) * cell_edge), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Die unterste Zelle der Form, davon die linke (dort sitzen die Sockel-Punkte).
## Die Punkte der Sockel unten links; die Runenplätze eines Stabs groß und mittig am unteren Ende
## seiner längsten Reihe (`socket_pips_along_shape`).
func _draw_socket_pips(cell_edge: float) -> void:
	if socket_pips_along_shape:
		var run := SocketPips.find_longest_run(_cells)
		SocketPips.draw_at(
			self,
			SocketPips.get_run_centers(run, socket_colors.size(), ui_config),
			SocketPips.get_rune_pip_radius(ui_config),
			socket_colors,
			socket_links,
			ui_config,
			socket_link_colors
		)
		return
	var pip_cell := _find_bottom_left_cell()
	SocketPips.draw(
		self,
		Rect2(Vector2(pip_cell) * cell_edge, Vector2(cell_edge, cell_edge)),
		socket_colors,
		socket_links,
		ui_config
	)


func _find_bottom_left_cell() -> Vector2i:
	var found := _cells[0]
	for cell in _cells:
		if cell.y > found.y or (cell.y == found.y and cell.x < found.x):
			found = cell
	return found


## Diagonale Streifen in einem Rechteck (Taschen und Stationen), von rechts oben nach links unten.
## Jede Linie läuft von einer Kante zur anderen, also nie über das Rechteck hinaus.
func _draw_stripes(rect: Rect2) -> void:
	var spacing := float(ui_config.bag_stripe_spacing_px)
	var offset := spacing
	while offset < rect.size.x + rect.size.y:
		var start := (
			rect.position + Vector2(minf(offset, rect.size.x), maxf(offset - rect.size.x, 0.0))
		)
		var end := (
			rect.position + Vector2(maxf(offset - rect.size.y, 0.0), minf(offset, rect.size.y))
		)
		draw_line(start, end, ui_config.bag_stripe_color, ui_config.bag_stripe_width_px)
		offset += spacing


## Die Außenkanten einer Zelle: x = links, y = oben, z = rechts, w = unten (1 = Außenkante, also
## ohne Nachbarzelle der Form dort).
func _get_outer_sides(cell: Vector2i) -> Vector4i:
	return Vector4i(
		0 if _cells.has(cell + Vector2i.LEFT) else 1,
		0 if _cells.has(cell + Vector2i.UP) else 1,
		0 if _cells.has(cell + Vector2i.RIGHT) else 1,
		0 if _cells.has(cell + Vector2i.DOWN) else 1
	)


## Das Rechteck der Zelle, an den Außenkanten um den Abstand `item_gap_px` nach innen gerückt. Ein
## deckendes Item überlappt sich an den Innenkanten um `item_seam_overlap_px`, damit zwischen den
## Zellen keine Naht bleibt.
func _get_cell_rect(cell: Vector2i, cell_edge: float, outer_sides: Vector4i) -> Rect2:
	var gap := float(ui_config.item_gap_px)
	var overlap := 0.0
	if _get_resting_background().a >= 1.0:
		overlap = float(ui_config.item_seam_overlap_px)
	return Rect2(Vector2(cell) * cell_edge, Vector2(cell_edge, cell_edge)).grow_individual(
		overlap if outer_sides.x == 0 else -gap,
		overlap if outer_sides.y == 0 else -gap,
		overlap if outer_sides.z == 0 else -gap,
		overlap if outer_sides.w == 0 else -gap
	)


func _get_style(outer_sides: Vector4i, is_glow: bool) -> StyleBoxFlat:
	var key := "%s%s%s%s%s" % [outer_sides.x, outer_sides.y, outer_sides.z, outer_sides.w, is_glow]
	if _style_cache.has(key):
		return _style_cache[key]
	var style := StyleBoxFlat.new()
	style.anti_aliasing = true
	var border_width_px := get_border_width_px()
	if is_glow:
		var glow_color := get_tile_border_color()
		glow_color.a = quality_look.glow_alpha
		style.draw_center = false
		style.border_color = glow_color
		border_width_px *= 2
	else:
		style.bg_color = _style_background
		style.border_color = get_tile_border_color()
	style.border_width_left = border_width_px * outer_sides.x
	style.border_width_top = border_width_px * outer_sides.y
	style.border_width_right = border_width_px * outer_sides.z
	style.border_width_bottom = border_width_px * outer_sides.w
	var radius := ui_config.item_corner_radius_px
	style.corner_radius_top_left = radius * outer_sides.x * outer_sides.y
	style.corner_radius_top_right = radius * outer_sides.z * outer_sides.y
	style.corner_radius_bottom_right = radius * outer_sides.z * outer_sides.w
	style.corner_radius_bottom_left = radius * outer_sides.x * outer_sides.w
	_style_cache[key] = style
	return style


## Baut die StyleBoxen neu, wenn sich Farben oder Randbreite geändert haben (Hover, Wahl,
## Qualität).
func _refresh_style_cache(background: Color, border_color: Color, border_width_px: int) -> void:
	var signature := "%s|%s|%d" % [background, border_color, border_width_px]
	if signature == _style_signature:
		return
	_style_signature = signature
	_style_background = background
	_style_cache.clear()


## Randstärke: die der Qualität, sonst die normale.
func get_border_width_px() -> int:
	if quality_look != null:
		return quality_look.border_width_px
	return ui_config.tile_border_width_px


## Nur die Zellen der Form gehören zum Item; bei einem Rahmen als Umrandung nur sein Griff.
func _has_point(point: Vector2) -> bool:
	var cell_edge := float(ui_config.cell_size_px)
	var point_cell := Vector2i(floori(point.x / cell_edge), floori(point.y / cell_edge))
	if is_outline():
		return _outline_handle_rect.has_point(point) or _outline_hit_cells.has(point_cell)
	return _cells.has(point_cell)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"select_item"):
		selected.emit(instance_id)
		accept_event()
		return
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	if click.shift_pressed:
		quick_move_requested.emit(instance_id)
		accept_event()
	elif click.double_click:
		activated.emit(instance_id)
		accept_event()


## Der Start des Ziehens. Das Item bleibt blass an seinem Platz, am Zeiger hängt sein Symbol, und
## solange es gezogen wird, dreht die Action `rotate_item` die Daten des Ziehens.
func _get_drag_data(_at_position: Vector2) -> Variant:
	_drag_data = GridDragData.create(
		instance_id, _item.id, grid_name, _rotation_quarter_turns, _is_mirrored, get_container_id()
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


## Der Infokasten: Name und Werte (`ItemTooltip`). Godot gibt ihn nach dem
## Anzeigen frei, jeder Aufruf baut einen neuen.
func _make_custom_tooltip(_for_text: String) -> Object:
	var tooltip := tooltip_scene.instantiate() as ItemTooltip
	var lines := extra_tooltip_lines.duplicate()
	lines.append_array(socket_lines)
	tooltip.set_accent_line(accent_tooltip_line, accent_tooltip_color)
	tooltip.set_sale_line(sale_line, sale_color)
	tooltip.set_affix_lines(affix_lines)
	tooltip.show_item(
		_item,
		_item_stats,
		lines,
		quality_look,
		show_label,
		detail_tooltip_lines,
		hint_tooltip_lines
	)
	return tooltip


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_is_drag_active = true
		_is_hovered = false
		_hover_amount = 0.0
		queue_redraw()
	elif what == NOTIFICATION_DRAG_END:
		_end_drag()


## Der Schriftzug des Items: bei höchstens `short_label_max_cells` Feldern der Kurzname, sonst der
## volle Name. Leer ohne Beschriftung (Flag aus).
func get_label_text() -> String:
	if not _uses_label():
		return ""
	return _item.get_grid_label(_cells.size(), ui_config.short_label_max_cells)


## Zeigt das Item Schriftzug und Farbe statt seines Symbols? Nur mit dem Flag und nur ohne Bild.
func _uses_label() -> bool:
	return show_label and _item != null and not _has_picture() and not _item is RelicItemDef


## Ein Relikt zeigt seinen Stein über die ganze Form, in der Farbe seiner Stufe.
func _layout_gem() -> void:
	var relic_item := _item as RelicItemDef
	if relic_item == null:
		if _gem != null:
			_gem.visible = false
		return
	if _gem == null:
		_gem = RelicGemIcon.new()
		add_child(_gem)
		# Unter den Beschriftungen, damit der Wert auf dem Stein lesbar bleibt.
		move_child(_gem, 0)
	_gem.visible = true
	_gem.position = Vector2.ZERO
	_gem.size = size
	_gem.setup(relic_item.relic, quality_look.color if quality_look != null else relic_item.color)


## Eine verderbte Rune trägt ihren Rahmen mit glimmenden Rissen und dem Zeichen ihres Bonus über
## dem Bild (PRD Barriere/Schwarzglut/Verderben 6.7).
func _layout_corruption_mark() -> void:
	if not (_item is CorruptedRuneItemDef or is_corrupted_gear):
		if _corruption_mark != null:
			_corruption_mark.visible = false
		return
	if _corruption_mark == null:
		_corruption_mark = CorruptedRuneMark.new()
		add_child(_corruption_mark)
	_corruption_mark.visible = true
	_corruption_mark.position = Vector2.ZERO
	_corruption_mark.size = size
	_corruption_mark.show_bonus(corrupted_bonus)


## Ein Unikat trägt seinen Schein über dem Bild (PRD Boss-Ressourcen und Unikate 5.1).
func _layout_unique_shine() -> void:
	if quality_look == null or not quality_look.is_unique:
		if _unique_shine != null:
			_unique_shine.visible = false
		return
	if _unique_shine == null:
		_unique_shine = UniqueShine.new()
		add_child(_unique_shine)
	_unique_shine.visible = true
	_unique_shine.position = Vector2.ZERO
	_unique_shine.size = size
	_unique_shine.setup(GameState.game_content.gear_affixes.unique, quality_look.accent_color)


## Der Rahmen der verderbten Rune, oder `null`, wenn das Item keiner ist.
func get_corruption_mark() -> CorruptedRuneMark:
	return _corruption_mark if _corruption_mark != null and _corruption_mark.visible else null


## Hat das Item ein Bild in der `ItemIconConfig` (nicht nur eine Platzhalter-Farbe)?
func _has_picture() -> bool:
	if _item == null or _icon == null or _icon.config == null:
		return false
	return _icon.config.get_texture(_item.icon_ref) != null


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
	_icon.visible = (not _uses_label() and not _item is RelicItemDef and not shows_shape_image())
	_layout_gem()
	_layout_corruption_mark()
	_layout_unique_shine()
	_layout_name_label()

	_hide_parts_for_outline()


## Der Schriftzug füllt das Rechteck um die Form, mittig; zu langer Text wird abgeschnitten, nie
## umgebrochen (`clip_text`).
func _layout_name_label() -> void:
	_layout_count_and_marker()
	_name_label.visible = _uses_label()
	if not _uses_label():
		return
	var font_size_px := ui_config.label_font_size_px
	if _cells.size() == 1:
		font_size_px = ui_config.label_single_cell_font_size_px
	_name_label.add_theme_font_size_override(&"font_size", font_size_px)
	_name_label.text = get_label_text()
	_name_label.position = Vector2.ZERO
	_name_label.size = size


## Die Mengenzahl unten rechts (nur bei Material) und die Marke oben links am Item.
func _layout_count_and_marker() -> void:
	_count_label.visible = _item is StackableItemDef or not value_text.is_empty()
	_count_label.text = value_text if not value_text.is_empty() else str(stack_count)
	_count_label.reset_size()
	_marker_label.visible = not marker_text.is_empty()
	_marker_label.text = marker_text
	_marker_label.reset_size()
	var inset_px := float(ui_config.corner_label_inset_px)
	var inset := Vector2(inset_px, inset_px)
	var bounds := Vector2(GridGeometry.get_shape_bounds(_cells)) * float(ui_config.cell_size_px)
	_count_label.position = bounds - _count_label.size - inset
	_marker_label.position = inset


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
	_fade_hover_to(1.0)


func _on_mouse_exited() -> void:
	_is_hovered = false
	_fade_hover_to(0.0)


## Fährt das Aufhellen in `ui_config.hover_tween_s` auf den Zielwert.
func _fade_hover_to(target_amount: float) -> void:
	if _hover_tween != null:
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_method(
		_set_hover_amount, _hover_amount, target_amount, ui_config.hover_tween_s
	)


func _set_hover_amount(new_amount: float) -> void:
	_hover_amount = new_amount
	queue_redraw()
