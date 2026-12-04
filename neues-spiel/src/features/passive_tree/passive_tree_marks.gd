class_name PassiveTreeMarks
extends RefCounted
## Was die Baum-Ansicht seit PRD Berufungen und Passivbaum 5.9 (Etappe 8) zusätzlich zeichnet:
## Zeichen und Vergabe-Effekt der Schlüsselknoten, das Zeichen „Wahl offen“ am großen Knoten, den
## Schimmer der Element-Cluster und die Zähler der Sektoren. Eigene Klasse, damit
## `PassiveTreeView` unter 1000 Zeilen bleibt; gezeichnet wird auf die Ansicht (`canvas`), Maße
## und Farben aus der `PassiveTreeUiConfig`.


## Ein frisch vergebener Schlüsselknoten (PRD 5.9): eine Welle in seiner Farbe läuft weit hinaus,
## sein Zeichen wächst und verblasst. Mit „Blitzen verringern“ nur der Ring der anderen Knoten.
static func draw_keystone_flash(
	canvas: CanvasItem,
	ui_config: PassiveTreeUiConfig,
	node: PassiveNode,
	center: Vector2,
	radius: float,
	progress: float
) -> void:
	if InterfaceService.is_flashing_reduced():
		return
	var wave := node.color.lightened(0.3)
	for lag: float in [0.0, 0.35]:
		var share := clampf(progress - lag, 0.0, 1.0) / (1.0 - lag)
		if share <= 0.0:
			continue
		wave.a = 1.0 - share
		var wave_radius := radius * (1.0 + share * (ui_config.keystone_flash_ring_scale - 1.0))
		canvas.draw_arc(
			center,
			wave_radius,
			0.0,
			TAU,
			PassiveTreeView.CIRCLE_POINTS,
			wave,
			maxf(4.0 * (1.0 - share), 1.0),
			true
		)
	var glyph_color := ui_config.keystone_glyph_color
	glyph_color.a = 1.0 - progress
	var shadow := ui_config.keystone_glyph_shadow_color
	shadow.a *= 1.0 - progress
	var grow := 1.0 + progress * (ui_config.keystone_flash_glyph_scale - 1.0)
	PassiveGlyphPainter.draw(
		canvas,
		node.glyph,
		center,
		radius * ui_config.keystone_glyph_scale * grow,
		glyph_color,
		shadow,
		maxf(radius * ui_config.keystone_glyph_width, 1.0)
	)


## Das Zeichen im Kern eines Schlüsselknotens; zu klein zum Lesen bleibt es weg.
static func draw_glyph(
	canvas: CanvasItem,
	ui_config: PassiveTreeUiConfig,
	glyph: PassiveKeystoneDef.Glyph,
	center: Vector2,
	radius: float,
	alpha: float
) -> void:
	if radius < ui_config.keystone_glyph_min_radius_px:
		return
	var color := ui_config.keystone_glyph_color
	color.a *= alpha
	var shadow := ui_config.keystone_glyph_shadow_color
	shadow.a *= alpha
	PassiveGlyphPainter.draw(
		canvas,
		glyph,
		center,
		radius * ui_config.keystone_glyph_scale,
		color,
		shadow,
		maxf(radius * ui_config.keystone_glyph_width, 1.0)
	)


## „Wahl offen“: eine Raute in der Akzentfarbe des Themas oben rechts am großen Knoten, mit hellem
## Punkt (Form, nicht nur Farbe); sie pulsiert, außer mit „Animationen reduzieren“.
static func draw_open_choice_mark(
	canvas: CanvasItem,
	ui_config: PassiveTreeUiConfig,
	center: Vector2,
	radius: float,
	accent: Color,
	time_s: float
) -> void:
	var pulse := 1.0
	if not InterfaceService.is_motion_reduced():
		pulse += 0.15 * sin(time_s * TAU * ui_config.specialization_marker_pulse_hz)
	var mark_radius := maxf(radius * ui_config.specialization_marker_scale * pulse, 4.0)
	var mark_center := center + Vector2(radius, -radius) * 0.8
	var diamond := PackedVector2Array()
	for index in 4:
		diamond.append(mark_center + Vector2.from_angle(TAU * index / 4.0 - PI / 2.0) * mark_radius)
	canvas.draw_colored_polygon(diamond, accent)
	diamond.append(diamond[0])
	canvas.draw_polyline(
		diamond, ui_config.keystone_glyph_shadow_color, maxf(mark_radius * 0.18, 1.0), true
	)
	canvas.draw_circle(mark_center, mark_radius * 0.3, ui_config.keystone_glyph_color)


## Der Schimmer der Element-Cluster: zwei Bögen in der Farbe des Kerns laufen langsam um die Scheibe
## (mit „Animationen reduzieren“ stehen sie).
static func draw_shimmer(
	canvas: CanvasItem,
	ui_config: PassiveTreeUiConfig,
	center: Vector2,
	plate_radius: float,
	color: Color,
	time_s: float
) -> void:
	var turn := 0.0
	if not InterfaceService.is_motion_reduced():
		turn = time_s * TAU * ui_config.shimmer_turns_per_s
	var shimmer := color
	shimmer.a = ui_config.shimmer_alpha
	var width := maxf(plate_radius * 0.06, 1.5)
	for start: float in [turn, turn + PI]:
		canvas.draw_arc(
			center,
			plate_radius * 0.86,
			start,
			start + 1.1,
			int(PassiveTreeView.CIRCLE_POINTS / 2.0),
			shimmer,
			width,
			true
		)


## Der Zähler unter einem Sektornamen (PRD 5.5): je Schwelle eine Raute (gefüllt = erreicht),
## darunter Punkte mit Bonus und die nächste Schwelle.
static func draw_sector_counter(
	canvas: CanvasItem,
	ui_config: PassiveTreeUiConfig,
	counter: PassiveSectorCounter,
	color: Color,
	name_center: Vector2,
	name_height: float,
	font: Font,
	zoom: float,
	is_above: bool
) -> void:
	var font_size := maxi(
		roundi(ui_config.sector_counter_font_size * zoom), ui_config.sector_counter_min_font_size
	)
	var pip_radius := maxf(ui_config.sector_pip_radius * zoom, 4.0)
	# Über dem Namen (Sektor oben im Baum), sonst darunter: immer vom Baum weg.
	var step := -1.0 if is_above else 1.0
	var pip_y := name_center.y + step * (name_height * 0.6 + pip_radius)
	for index in counter.step_count:
		var pip_center := Vector2(
			name_center.x + (index - (counter.step_count - 1) / 2.0) * pip_radius * 3.0, pip_y
		)
		var diamond := PackedVector2Array()
		for corner in 4:
			diamond.append(pip_center + Vector2.from_angle(TAU * corner / 4.0) * pip_radius)
		if index < counter.reached_count:
			canvas.draw_colored_polygon(diamond, color)
		diamond.append(diamond[0])
		canvas.draw_polyline(diamond, color, maxf(pip_radius * 0.2, 1.0), true)
	var next_color := Color(color, ui_config.sector_next_alpha)
	var baseline := pip_y + pip_radius + font_size * 1.2
	var lines: Array[String] = [counter.points_text, counter.next_text]
	if is_above:
		baseline = pip_y - pip_radius - font_size * 1.6
		lines.reverse()
	for line: String in lines:
		var line_size := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		canvas.draw_string(
			font,
			Vector2(name_center.x - line_size.x / 2.0, baseline),
			line,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			color if line == counter.points_text else next_color
		)
		baseline += font_size * 1.25
