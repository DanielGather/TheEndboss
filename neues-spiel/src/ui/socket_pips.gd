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


## Zeichnet die Punkte unten links in `cell_rect` (der unterste linke Zelle des Items).
static func draw(
	canvas: CanvasItem,
	cell_rect: Rect2,
	colors: PackedColorArray,
	links: PackedInt32Array,
	ui_config: InventoryGridUiConfig
) -> void:
	var radius := float(ui_config.socket_pip_radius_px)
	var spacing := float(ui_config.socket_pip_spacing_px)
	var inset := float(ui_config.socket_pip_inset_px)
	var first := cell_rect.position + Vector2(inset + radius, cell_rect.size.y - inset - radius)
	for link in links:
		var start := first + Vector2(spacing * link, 0.0)
		canvas.draw_line(
			start, start + Vector2(spacing, 0.0), colors[link], ui_config.socket_link_width_px
		)
	for index in colors.size():
		var center := first + Vector2(spacing * index, 0.0)
		if colors[index].a > 0.0:
			canvas.draw_circle(center, radius, colors[index])
			canvas.draw_circle(center, radius, ui_config.socket_outline_color, false, 1.0, true)
		else:
			canvas.draw_circle(center, radius, ui_config.socket_free_color, false, 1.5, true)
