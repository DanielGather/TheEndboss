class_name ItemArtHeadwear
extends RefCounted
## Kopfbedeckungen über 2x2 Zellen, von vorn (Vorbild: CFBTS `FigureParts.head` für Helm und
## Kapuze; der Hut ist neu): Helm mit Sehschlitz, Kapuze mit dunkler Öffnung, Eisenhut mit Krempe.


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func helmet(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	var metal := palette.main
	var is_grim := style == ItemArtEntry.Style.GRIM
	if is_grim:
		for side: float in [-1.0, 1.0]:
			var horn := _pts([30, -10, 50, -24, 57, -56, 42, -40, 28, -32])
			if side < 0.0:
				horn = ItemArtShapes.flipped(horn)
			painter.shape(horn, ItemArtPalette.BONE.darkened(0.1), 3.0)
	else:
		# Helmbusch-Kamm über dem Scheitel.
		painter.shape(_pts([-4, -44, 0, -58, 4, -44, 5, -20, -5, -20]), palette.trim, 1.6)
	var dome := ItemArtShapes.mirrored(
		_pts([0, -50, 24, -45, 40, -26, 44, 4, 41, 38, 28, 52, 0, 55])
	)
	painter.shape(ItemArtShapes.smooth(dome, 5), metal, 6.0)
	painter.line(Vector2(-40, -16), Vector2(40, -16), palette.light, 2.6)
	if is_grim:
		var visor := _pts([-31, -9, 31, -9, 31, 4, 6, 6, 5, 46, -5, 46, -6, 6, -31, 4])
		painter.fill(visor, ItemArtPalette.VOID)
		for side: float in [-1.0, 1.0]:
			painter.glow(Vector2(side * 16.0, -2.0), 8.0, Color(palette.accent, 0.9), 14)
			painter.fill(
				ItemArtShapes.ellipse(Vector2(side * 16.0, -2.5), 5.5, 2.4),
				palette.accent.lightened(0.4)
			)
		painter.line(Vector2(0, -46), Vector2(0, -18), palette.light, 2.6)
		return
	painter.fill(ItemArtShapes.rounded_rect(Rect2(-31, -9, 62, 12), 3.0), ItemArtPalette.VOID)
	painter.shape(
		ItemArtShapes.rounded_rect(Rect2(-5, -18, 10, 46), 3.0), metal.lightened(0.14), 2.0
	)
	for row in 2:
		for column in 2:
			painter.dot(Vector2(16.0 + column * 9.0, 16.0 + row * 10.0), 2.2, ItemArtPalette.VOID)
			painter.dot(Vector2(-16.0 - column * 9.0, 16.0 + row * 10.0), 2.2, ItemArtPalette.VOID)
	for rivet_x: float in [-30.0, -15.0, 15.0, 30.0]:
		painter.dot(Vector2(rivet_x, -24.0), 2.0, palette.dark)


## Stoffkapuze mit dunkler Gesichtsöffnung und zwei leuchtenden Augen.
static func hood(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	var cloth := palette.main
	var outline := _pts(
		[-6, -57, 22, -42, 42, -12, 47, 26, 34, 50, 0, 56, -34, 50, -47, 26, -43, -12, -26, -40]
	)
	painter.shape(ItemArtShapes.smooth(outline, 5), cloth, 6.0)
	var opening := _pts([0, -24, 22, -10, 27, 18, 15, 40, -15, 40, -27, 18, -22, -10])
	painter.fill(ItemArtShapes.smooth(_grown(opening, 1.12), 5), palette.trim)
	painter.fill(ItemArtShapes.smooth(opening, 5), ItemArtPalette.VOID)
	for side: float in [-1.0, 1.0]:
		painter.glow(Vector2(side * 10.0, 8.0), 8.0, Color(palette.accent, 0.85), 14)
		painter.fill(ItemArtShapes.ellipse(Vector2(side * 10.0, 8.0), 4.6, 2.6), palette.accent)
	painter.line(Vector2(-36, -8), Vector2(-14, -44), palette.dark, 2.4)
	painter.line(Vector2(38, 0), Vector2(20, -34), palette.dark, 2.4)
	painter.shape(_pts([-5, 44, 5, 44, 0, 54]), palette.trim, 1.0)


## Eisenhut: runde Kuppe auf breiter Krempe, mit Band und Nieten.
static func hat(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	var metal := palette.main
	painter.shape(ItemArtShapes.ellipse(Vector2(0, 24), 56.0, 19.0, 36), metal.darkened(0.1), 4.0)
	painter.fill(ItemArtShapes.ellipse(Vector2(0, 21), 40.0, 10.0, 32), palette.dark.darkened(0.2))
	var dome := ItemArtShapes.mirrored(_pts([0, -48, 22, -43, 35, -24, 39, 4, 32, 20, 0, 27]))
	painter.shape(ItemArtShapes.smooth(dome, 5), metal, 6.0)
	var band := ItemArtShapes.arc(Vector2(0, 4), 38.0, 14.0, PI * 0.06, PI * 0.94, 18)
	painter.edged_polyline(band, palette.trim, 3.4)
	for rivet in 5:
		painter.dot(band[2 + rivet * 3 + rivet / 4], 2.0, palette.dark)
	painter.shape(ItemArtShapes.circle(Vector2(0, -49), 5.0, 14), palette.trim, 1.4)
	painter.line(Vector2(0, -42), Vector2(0, -8), palette.light, 2.4)


## Punkte um den Schwerpunkt vergrößert.
static func _grown(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var center := Vector2.ZERO
	for point in points:
		center += point
	center /= points.size()
	var result := PackedVector2Array()
	for point in points:
		result.append(center + (point - center) * factor)
	return result
