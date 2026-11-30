class_name ItemArtJewellery
extends RefCounted
## Ringe, Siegelringe, Amulette und die lange Halskette (Vorbild: CFBTS `ItemIcons._ring` und
## `_amulet`). Ringe und Amulette füllen eine Zelle, die Halskette zwei übereinander.

const BAND_CENTER: Vector2 = Vector2(0.0, 8.0)
const BAND_INNER: float = 12.5
const BAND_OUTER: float = 19.5


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func ring(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	_band(painter, palette.main)
	var gem := palette.accent
	if style == ItemArtEntry.Style.ARCANE:
		# Krallenfassung: zwei Zacken halten den Stein.
		painter.shape(_pts([-11, -8, -13, -20, -5, -12]), palette.trim, 0.8)
		painter.shape(_pts([11, -8, 13, -20, 5, -12]), palette.trim, 0.8)
	painter.shape(_pts([-9.5, -15, 0, -27, 9.5, -15, 0, -5]), gem, 2.2)
	painter.line(Vector2(-4, -15.5), Vector2(0, -21.5), gem.lightened(0.55), 1.6)


## Siegelring: eine Platte mit Prägung statt eines Steins.
static func signet_ring(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	_band(painter, palette.main)
	var plate := ItemArtShapes.rounded_rect(Rect2(-14, -26, 28, 19), 4.5)
	if style == ItemArtEntry.Style.GRIM:
		plate = _pts([-14, -26, 14, -26, 14, -14, 0, -5, -14, -14])
	painter.shape(plate, palette.light, 2.2)
	var engraving := palette.dark.darkened(0.3)
	if style == ItemArtEntry.Style.GRIM:
		painter.line(Vector2(0, -22), Vector2(0, -10), engraving, 2.2)
		painter.line(Vector2(-5, -18), Vector2(5, -18), engraving, 2.2)
		return
	painter.polyline(ItemArtShapes.arc(Vector2(0, -16.5), 4.6, 4.6, 0.0, TAU, 14), engraving, 1.8)
	painter.dot(Vector2(0, -16.5), 1.5, engraving)


static func amulet(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	var chain := ItemArtShapes.arc(Vector2(0, -28), 24.0, 24.0, PI * 0.04, PI * 0.96)
	painter.edged_polyline(chain, palette.light, 2.4)
	painter.push(Transform2D(0.0, Vector2(1.12, 1.12), 0.0, Vector2(0, -5)))
	_pendant(painter, palette, style)
	painter.pop()


## Die Kette hängt über beide Zellen, der Anhänger sitzt in der unteren.
static func necklace(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	var chain := ItemArtShapes.arc(Vector2(0, -58), 22.0, 70.0, PI * 0.03, PI * 0.97, 28)
	painter.edged_polyline(chain, palette.light, 2.6)
	for index in range(1, chain.size() - 1, 2):
		painter.dot(chain[index], 2.3, palette.main)
	painter.push(Transform2D(0.0, Vector2(1.55, 1.55), 0.0, Vector2(0, 14)))
	_pendant(painter, palette, style)
	painter.pop()


## Der Ring von vorn: zwei Halbbögen mit Umriss, oben links ein Glanzlicht.
static func _band(painter: ItemArtPainter, color: Color) -> void:
	var edge := painter.outline_width
	for half in 2:
		painter.fill(
			ItemArtShapes.arc_band(
				BAND_CENTER, BAND_INNER - edge, BAND_OUTER + edge, PI * half, PI * half + PI, 20
			),
			ItemArtPainter.OUTLINE
		)
	for half in 2:
		painter.fill(
			ItemArtShapes.arc_band(
				BAND_CENTER, BAND_INNER, BAND_OUTER, PI * half, PI * half + PI, 20
			),
			color
		)
	painter.fill(
		ItemArtShapes.arc_band(BAND_CENTER, BAND_INNER, BAND_INNER + 2.2, 0.1, PI - 0.1, 14),
		ItemArtPainter.shade_color(color)
	)
	painter.fill(
		ItemArtShapes.arc_band(BAND_CENTER, BAND_OUTER - 2.4, BAND_OUTER, PI * 1.08, PI * 1.62, 10),
		ItemArtPainter.rim_color(color)
	)


## Anhänger mit Stein, die Öse bei (0, -3).
static func _pendant(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	var gem := palette.accent
	if style == ItemArtEntry.Style.GRIM:
		painter.shape(_pts([0, -5, 14, 5, 11, 20, 0, 29, -11, 20, -14, 5]), palette.main, 2.6)
		painter.shape(_pts([0, 2, 8, 8, 6, 17, 0, 23, -6, 17, -8, 8]), gem, 1.6)
	else:
		var frame := _pts([0, -5, 12, 5, 10, 20, 0, 28, -10, 20, -12, 5])
		painter.shape(ItemArtShapes.smooth(frame, 4), palette.main, 2.6)
		var stone := _pts([0, 2, 7, 8, 6, 17, 0, 22, -6, 17, -7, 8])
		painter.shape(ItemArtShapes.smooth(stone, 4), gem, 1.6)
	painter.line(Vector2(-2.5, 8), Vector2(-3.5, 14), gem.lightened(0.55), 1.5)
