class_name FrameBonusLayer
extends Control
## Die Rahmen-Schicht über den Items eines Rasters (PRD Juwelier 9.1 und 9.2): getönte Bonusfelder
## mit dünnem Rand (so bleiben sie auch unter einem Item sichtbar), der Füllstand am Rahmen, das
## Leuchten eines vollen Rahmens (sanftes Pulsieren per Tween) und die Hervorhebung beim Ziehen. Sie
## fängt keine Maus ab. Farben, Maße und Zeiten stehen in der `FrameUiConfig`; was gezeichnet wird,
## sagt das Raster (`show_frames`, `show_highlight`): Die Schicht kennt weder Spielstand noch
## Regeln.
##
## Im aktiven Raster liegt ein Rahmen als Umrandung (PRD_Rahmen_Umrandung 4, Wunsch von Daniel vom
## 22.11.2026, `FrameDisplay.is_outline`): Statt getönter Felder zieht die Schicht eine dünne
## Linie in der Farbe des Typs (Daniel 24.11.2026)
## um die Außenkanten der Fläche und zeichnet über allen Linien den Griff mit Symbol
## an ihrer oberen linken Ecke. Steht die Maus auf dem Griff (`show_hovered`), wird die Linie
## breiter und der Griff hell; ein voller Rahmen leuchtet um die Linie. Der Füllstand steht dann im
## Infokasten des Griffs statt im Raster. Ein voller Rahmen leuchtet auf seiner ganzen Fläche, und
## liegt jedes Feld des aktiven Rasters in einer Fläche (`show_full_grid`), bekommt das Raster eine
## goldene, pulsierende Umrandung (Daniel 23.11.2026).
##
## Außerhalb des aktiven Rasters (Lager, Taschen, Fächer) liegt ein Rahmen genauso, belegt dort aber
## seine Fläche (Daniel 23.11.2026, `FrameDisplay.is_dimmed`): Dann ist die Fläche zusätzlich
## getönt, damit man sieht, dass sie belegt ist.

## Die Rahmen, die gezeichnet werden. Leer = nichts.
var frames: Array[FrameDisplay] = []
## Die hervorgehobenen Zellen beim Ziehen. Leer = keine Hervorhebung.
var highlight_cells: Array[Vector2i] = []
## Die Farbe der hervorgehobenen Zellen.
var highlight_color: Color = Color.TRANSPARENT
## Der Rahmen, auf dessen Griff die Maus steht (leer = keiner).
var hovered_frame_id: String = ""
## Liegt jedes Feld des Rasters in einer Fläche (goldene Umrandung)?
var is_grid_full: bool = false

var _grid_size: Vector2i = Vector2i.ZERO

var _frame_ui_config: FrameUiConfig
var _cell_size_px: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _glow_alpha: float = 0.0
var _glow_tween: Tween = null


func _exit_tree() -> void:
	_stop_glow()


## Wieder eingehängt (z. B. ein Fenster wird umgehängt): Das Leuchten läuft weiter, wenn es soll.
func _enter_tree() -> void:
	if _has_glowing_frame():
		_start_glow()


## Kantenlänge einer Zelle, linke obere Ecke der Zelle 0,0 im Raster (hinter dem Rahmen) und die
## Config der Darstellung.
func configure(cell_size_px: int, origin: Vector2, frame_ui_config: FrameUiConfig) -> void:
	_cell_size_px = float(cell_size_px)
	_origin = origin
	_frame_ui_config = frame_ui_config
	queue_redraw()


## Zeigt diese Rahmen; das Leuchten läuft, solange mindestens ein sichtbarer Rahmen voll ist.
func show_frames(new_frames: Array[FrameDisplay]) -> void:
	frames = new_frames
	if _has_glowing_frame():
		_start_glow()
	else:
		_stop_glow()
	queue_redraw()


func show_highlight(cells: Array[Vector2i], color: Color) -> void:
	highlight_cells = cells
	highlight_color = color
	queue_redraw()


func clear_highlight() -> void:
	highlight_cells = []
	queue_redraw()


## Hebt die Umrandung dieses Rahmens hervor (die Maus steht auf seinem Griff); leer = keinen.
func show_hovered(instance_id: String) -> void:
	hovered_frame_id = instance_id
	queue_redraw()


## Zeigt die goldene Umrandung um das ganze Raster dieser Größe (oder nimmt sie weg).
func show_full_grid(is_full: bool, grid_size: Vector2i) -> void:
	is_grid_full = is_full
	_grid_size = grid_size
	if _has_glowing_frame():
		_start_glow()
	else:
		_stop_glow()
	queue_redraw()


## Pulsiert die Leuchtfarbe gerade (mindestens ein Rahmen ist voll)?
func is_glowing() -> bool:
	return _glow_tween != null and _glow_tween.is_valid()


## Die aktuelle Deckkraft der Leuchtfarbe (zwischen `glow_min_alpha` und `glow_max_alpha`).
func get_glow_alpha() -> float:
	return _glow_alpha


func _draw() -> void:
	if _frame_ui_config == null:
		return
	for frame in frames:
		if frame.is_outline:
			if frame.is_dimmed:
				var area_color := frame.accent_color
				area_color.a = _frame_ui_config.bonus_cell_color.a
				for cell in frame.bonus_cells:
					draw_rect(_cell_rect(cell), area_color)
			_draw_outline(frame)
			continue
		_draw_bonus_cells(frame)
		if _is_glowing(frame):
			_draw_glow(frame)
		if not frame.fill_text.is_empty():
			_draw_fill_text(frame)
	for frame in frames:
		if frame.is_outline:
			_draw_handle(frame)
	if is_grid_full:
		_draw_full_grid()
	for cell in highlight_cells:
		draw_rect(_cell_rect(cell), highlight_color)


## Der pulsierende goldene Schein außen um das voll umrahmte Raster (den goldenen Rand selbst
## zeichnet das Raster, `ItemGridBoard.get_border_color`).
func _draw_full_grid() -> void:
	var glow_width := _frame_ui_config.full_grid_glow_width_px
	if glow_width <= 0.0:
		return
	var grid_rect := Rect2(_origin, Vector2(_grid_size) * _cell_size_px)
	var glow_color := _frame_ui_config.full_grid_border_color
	glow_color.a = minf(1.0, _glow_alpha * _frame_ui_config.full_grid_glow_factor)
	draw_rect(grid_rect.grow(glow_width / 2.0), glow_color, false, glow_width)


## Die Linie um die Außenkanten der Fläche (Kanten zu einer Zelle, die nicht zur Fläche gehört);
## ein voller Rahmen leuchtet darunter.
func _draw_outline(frame: FrameDisplay) -> void:
	var is_hovered := frame.instance_id == hovered_frame_id
	var width := _frame_ui_config.outline_width_px
	if is_hovered:
		width = _frame_ui_config.outline_hover_width_px
	var edges := FrameOutline.get_outer_edges(frame.bonus_cells, _cell_size_px, _origin)
	if _is_glowing(frame):
		var area_color := _frame_ui_config.complete_glow_color
		area_color.a = minf(1.0, _glow_alpha * _frame_ui_config.complete_area_glow_factor)
		for cell in frame.bonus_cells:
			draw_rect(_cell_rect(cell), area_color)
	if _is_glowing(frame) and _frame_ui_config.outline_glow_width_px > 0.0:
		var glow_color := _frame_ui_config.complete_glow_color
		glow_color.a = _glow_alpha
		for edge in edges:
			draw_line(edge[0], edge[1], glow_color, _frame_ui_config.outline_glow_width_px)
	for edge in edges:
		draw_line(edge[0], edge[1], frame.accent_color, width)


## Der Griff: ein kleines Feld mit Rand und Symbol, mittig auf der Ecke der Fläche; hell, solange
## die Maus darauf steht.
func _draw_handle(frame: FrameDisplay) -> void:
	var rect := frame.get_handle_rect(_cell_size_px, _frame_ui_config.handle_size_px)
	rect.position += _origin
	var is_hovered := frame.instance_id == hovered_frame_id
	var background := _frame_ui_config.handle_background_color
	var icon_color := frame.accent_color
	if is_hovered:
		background = frame.accent_color
		icon_color = _frame_ui_config.handle_hover_icon_color
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = frame.accent_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(int(rect.size.x / 4.0))
	draw_style_box(style, rect)
	var icon_rect := rect.grow(-rect.size.x * 0.18)
	draw_texture_rect(_frame_ui_config.handle_icon, icon_rect, false, icon_color)


func _draw_bonus_cells(frame: FrameDisplay) -> void:
	var tint := _dimmed(_frame_ui_config.bonus_cell_color, frame)
	var border_color := _frame_ui_config.bonus_cell_color
	border_color.a = _dimmed_alpha(_frame_ui_config.bonus_cell_border_alpha, frame)
	var border_width := float(_frame_ui_config.bonus_cell_border_px)
	for cell in frame.bonus_cells:
		var cell_rect := _cell_rect(cell)
		draw_rect(cell_rect, tint)
		if border_width > 0.0:
			draw_rect(cell_rect.grow(-border_width / 2.0), border_color, false, border_width)


func _draw_glow(frame: FrameDisplay) -> void:
	var glow_color := _frame_ui_config.complete_glow_color
	glow_color.a = _glow_alpha
	for cell in frame.bonus_cells:
		draw_rect(_cell_rect(cell), glow_color)
	for cell in frame.frame_cells:
		draw_rect(_cell_rect(cell), glow_color)


func _draw_fill_text(frame: FrameDisplay) -> void:
	var text_color := _frame_ui_config.fill_label_color
	if frame.is_complete:
		text_color = _frame_ui_config.complete_glow_color
	var font_size := _frame_ui_config.fill_label_font_size_px
	var label_position := (
		_cell_rect(frame.get_label_cell()).position + Vector2(3.0, font_size + 1.0)
	)
	draw_string(
		get_theme_default_font(), label_position, frame.fill_text, 0, -1, font_size, text_color
	)


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(cell) * _cell_size_px, Vector2.ONE * _cell_size_px)


## Gedämpft (Lager) wird die Farbe durchsichtiger.
func _dimmed(color: Color, frame: FrameDisplay) -> Color:
	var dimmed_color := color
	dimmed_color.a = _dimmed_alpha(color.a, frame)
	return dimmed_color


func _dimmed_alpha(alpha: float, frame: FrameDisplay) -> float:
	return alpha * _frame_ui_config.storage_dim_factor if frame.is_dimmed else alpha


func _is_glowing(frame: FrameDisplay) -> bool:
	return frame.is_complete and not frame.is_dimmed


func _has_glowing_frame() -> bool:
	if _frame_ui_config == null:
		return false
	if is_grid_full:
		return true
	for frame in frames:
		if _is_glowing(frame):
			return true
	return false


func _start_glow() -> void:
	if is_glowing():
		return
	var half_pulse_s := _frame_ui_config.glow_pulse_duration_s / 2.0
	_set_glow_alpha(_frame_ui_config.glow_min_alpha)
	_glow_tween = create_tween().set_loops()
	_glow_tween.tween_method(
		_set_glow_alpha,
		_frame_ui_config.glow_min_alpha,
		_frame_ui_config.glow_max_alpha,
		half_pulse_s
	)
	_glow_tween.tween_method(
		_set_glow_alpha,
		_frame_ui_config.glow_max_alpha,
		_frame_ui_config.glow_min_alpha,
		half_pulse_s
	)


func _stop_glow() -> void:
	if _glow_tween != null:
		_glow_tween.kill()
		_glow_tween = null
	_glow_alpha = 0.0


func _set_glow_alpha(alpha: float) -> void:
	_glow_alpha = alpha
	queue_redraw()
