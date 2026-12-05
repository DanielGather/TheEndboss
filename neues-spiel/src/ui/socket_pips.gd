class_name SocketPips
extends RefCounted
## Die Sockel eines Items im Raster und im Infokasten (PRD_Sockel_Praegen 5.3): je Sockel ein Punkt
## (leer = Umriss, belegt = gefüllt in der Farbe der Relikt-Stufe, ein 1×2-Relikt = zwei verbundene
## Punkte) und die Zeile „Sockel: ◆ Glutsplitter (Feuerball +17 %) · ◇ frei“ mit dem Hinweis, dass
## Relikte nur im Dungeon wirken. Texte aus der `RelicVisualConfig`, Maße aus der
## `InventoryGridUiConfig`.

## Farbe eines freien Sockels in `build_colors`.
const FREE: Color = Color(0.0, 0.0, 0.0, 0.0)


## Je Sockel eine Farbe (`FREE` = frei), so viele wie das Item Sockel hat.
static func build_colors(sockets: ItemSockets, game_content: GameContent) -> PackedColorArray:
	var colors := PackedColorArray()
	for index in sockets.minted.size():
		var relic := game_content.relics.get_relic(sockets.minted[index].relic_id)
		var color := (
			game_content.relics.visual.get_tier_color(relic.tier) if relic != null else Color.WHITE
		)
		for socket in sockets.costs[index]:
			if colors.size() < sockets.count:
				colors.append(color)
	while colors.size() < sockets.count:
		colors.append(FREE)
	return colors


## Die Sockel, deren Punkt mit dem nächsten verbunden ist (die erste Hälfte eines 1×2-Relikts).
static func build_links(sockets: ItemSockets) -> PackedInt32Array:
	var links := PackedInt32Array()
	var socket_index := 0
	for cost in sockets.costs:
		for part in cost - 1:
			if socket_index + part + 1 < sockets.count:
				links.append(socket_index + part)
		socket_index += cost
	return links


## Die Zeilen im Infokasten; ohne Sockel und ohne Relikte keine.
static func build_lines(sockets: ItemSockets, game_content: GameContent) -> Array[String]:
	var lines: Array[String] = []
	if sockets.count == 0 and sockets.minted.is_empty():
		return lines
	var visual := game_content.relics.visual
	var parts: PackedStringArray = []
	for index in sockets.minted.size():
		var relic_text := describe_minted(sockets.minted[index], game_content)
		if not sockets.fits[index]:
			lines.append(visual.socket_no_room_format.format({"relic": relic_text}))
			continue
		parts.append(visual.socket_filled_mark.repeat(sockets.costs[index]) + " " + relic_text)
	for free_socket in sockets.get_free():
		parts.append(visual.socket_free_text)
	if not parts.is_empty():
		lines.push_front(
			visual.socket_line_format.format({"sockets": visual.socket_separator.join(parts)})
		)
	lines.append(visual.sockets_dungeon_hint)
	return lines


## Die Zeilen bei gehaltener Alt-Taste: je geprägtes Relikt Name, Beschreibung mit Wert, Bereich
## und Wurf.
static func build_detail_lines(sockets: ItemSockets, game_content: GameContent) -> Array[String]:
	var lines: Array[String] = []
	for minted in sockets.minted:
		var relic := game_content.relics.get_relic(minted.relic_id)
		if relic == null:
			continue
		lines.append("%s: %s" % [relic.display_name, relic.describe(minted.rolls_t)])
		lines.append_array(RelicLook.detail_lines(relic, minted.rolls_t, game_content))
	return lines


## „Glutsplitter (Feuerball +17 %)“; ohne Kurzbeschreibung nur der Name.
static func describe_minted(minted: MintedRelic, game_content: GameContent) -> String:
	var relic := game_content.relics.get_relic(minted.relic_id)
	if relic == null:
		return minted.relic_id
	var short := relic.describe_short(minted.rolls_t)
	return relic.display_name if short.is_empty() else "%s (%s)" % [relic.display_name, short]


## Die längste gerade Reihe von Zellen einer Form, an der eine Punktreihe ganz im Item bleibt (die
## Runenplätze eines Stabs): `start` ist ihre oberste bzw. linke Zelle, `is_vertical` ihre
## Richtung. Bei gleicher Länge senkrecht (von oben nach unten), sonst die linke bzw. obere Reihe.
static func find_longest_run(cells: Array[Vector2i]) -> Dictionary:
	var best := {"start": cells[0], "is_vertical": true, "length": 0}
	for is_vertical: bool in [true, false]:
		for cell in cells:
			var step := Vector2i(0, 1) if is_vertical else Vector2i(1, 0)
			if cells.has(cell - step):
				continue
			var length := 1
			while cells.has(cell + step * length):
				length += 1
			var is_earlier: bool = (
				length == best["length"]
				and is_vertical == best["is_vertical"]
				and (cell.x < best["start"].x if is_vertical else cell.y < best["start"].y)
			)
			if length > best["length"] or is_earlier:
				best = {"start": cell, "is_vertical": is_vertical, "length": length}
	return best


## Wo die Sockel-Punkte liegen: unten links in `cell_rect`, in einer Reihe nach rechts.
static func get_centers(
	cell_rect: Rect2, count: int, ui_config: InventoryGridUiConfig
) -> PackedVector2Array:
	var radius := float(ui_config.socket_pip_radius_px)
	var edge := float(ui_config.socket_pip_inset_px) + radius
	var first := cell_rect.position + Vector2(edge, cell_rect.size.y - edge)
	var centers := PackedVector2Array()
	for index in count:
		centers.append(first + Vector2(float(ui_config.socket_pip_spacing_px) * index, 0.0))
	return centers


## Radius eines Runenplatz-Punkts am Stab: Sein Durchmesser nimmt `rune_pip_width_share` der
## Breite einer Zelle ein.
static func get_rune_pip_radius(ui_config: InventoryGridUiConfig) -> float:
	return float(ui_config.cell_size_px) * ui_config.rune_pip_width_share * 0.5


## Wo die Runenplatz-Punkte eines Stabs liegen: mittig auf seiner längsten Reihe (`run` aus
## `find_longest_run`) und an deren unterem Ende gestapelt, der erste Punkt zuoberst. Bei einem
## liegenden Stab mittig auf der Reihe und an ihrem rechten Ende.
static func get_run_centers(
	run: Dictionary, count: int, ui_config: InventoryGridUiConfig
) -> PackedVector2Array:
	var cell_edge := float(ui_config.cell_size_px)
	var radius := get_rune_pip_radius(ui_config)
	var step := radius * 2.0 + float(ui_config.rune_pip_gap_px)
	var start: Vector2i = run["start"]
	var length: int = run["length"]
	var along := Vector2(0.0, 1.0) if run["is_vertical"] else Vector2(1.0, 0.0)
	var across := Vector2(1.0, 0.0) if run["is_vertical"] else Vector2(0.0, 1.0)
	var last := (
		Vector2(start) * cell_edge
		+ across * cell_edge * 0.5
		+ along * (cell_edge * length - float(ui_config.socket_pip_inset_px) - radius)
	)
	var centers := PackedVector2Array()
	for index in count:
		centers.append(last - along * step * (count - 1 - index))
	return centers


## Zeichnet die Sockel-Punkte unten links in `cell_rect` (der untersten linken Zelle des Items).
static func draw(
	canvas: CanvasItem,
	cell_rect: Rect2,
	colors: PackedColorArray,
	links: PackedInt32Array,
	ui_config: InventoryGridUiConfig
) -> void:
	draw_at(
		canvas,
		get_centers(cell_rect, colors.size(), ui_config),
		float(ui_config.socket_pip_radius_px),
		colors,
		links,
		ui_config
	)


## Zeichnet je Mitte einen Punkt mit diesem Radius: frei = Umriss, belegt = gefüllt in seiner Farbe.
## `link_colors` (so viele wie `links`) färbt die Verbindungen, z. B. in der Farbe eines Runenworts
## (PRD Zauber, Auslöser, Runenwörter 6.4); sonst in der Farbe des ersten Punkts.
static func draw_at(
	canvas: CanvasItem,
	centers: PackedVector2Array,
	radius: float,
	colors: PackedColorArray,
	links: PackedInt32Array,
	ui_config: InventoryGridUiConfig,
	link_colors: PackedColorArray = PackedColorArray()
) -> void:
	for link_index in links.size():
		var link := links[link_index]
		var color := colors[link]
		if link_colors.size() == links.size():
			color = link_colors[link_index]
		canvas.draw_line(centers[link], centers[link + 1], color, ui_config.socket_link_width_px)
	for index in colors.size():
		var center := centers[index]
		if colors[index].a > 0.0:
			canvas.draw_circle(center, radius, colors[index])
			canvas.draw_circle(center, radius, ui_config.socket_outline_color, false, 1.0, true)
		else:
			canvas.draw_circle(center, radius, ui_config.socket_free_color, false, 1.5, true)
