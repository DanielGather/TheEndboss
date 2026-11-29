class_name ItemArtLegwear
extends RefCounted
## Beinkleider über 2x3 Zellen (Hose und Beinschienen) und das Schulterpaar über drei Zellen
## nebeneinander. Beides gibt es in CFBTS nicht als Item-Bild und ist hier neu gezeichnet.


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


## Hose (`is_cloth`) oder Beinschienen: zwei Beine mit Bund, bei Beinschienen mit Kniekacheln
## und Schienbeinplatten.
static func legs(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style, is_cloth: bool
) -> void:
	var main := palette.main
	var outline := _pts(
		[-47, -78, 47, -78, 52, 84, 9, 84, 3, -22, 0, -28, -3, -22, -9, 84, -52, 84]
	)
	painter.shape(outline, main if is_cloth else main.darkened(0.14), 6.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-50, -88, 100, 16), 4.0), palette.dark, 2.6)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-9, -90, 18, 20), 3.0), palette.trim, 2.0)
	painter.fill(ItemArtShapes.rounded_rect(Rect2(-4, -85, 8, 10), 2.0), palette.dark)
	if is_cloth:
		_cloth_details(painter, palette)
		return
	for side: float in [-1.0, 1.0]:
		var shin := _pts([9, 22, 49, 22, 51, 82, 10, 82])
		var thigh := _pts([6, -66, 46, -66, 48, -8, 7, -8])
		if side < 0.0:
			shin = ItemArtShapes.flipped(shin)
			thigh = ItemArtShapes.flipped(thigh)
		painter.shape(thigh, main, 4.0)
		painter.shape(shin, main.lightened(0.08), 4.0)
		painter.line(Vector2(side * 29.5, 34), Vector2(side * 30.5, 76), palette.light, 2.4)
		var knee := Vector2(side * 29.0, 8.0)
		if style == ItemArtEntry.Style.GRIM:
			painter.shape(_pts([knee.x - 9.0, 0, knee.x, -24, knee.x + 9.0, 0]), palette.light, 1.2)
		painter.shape(ItemArtShapes.ellipse(knee, 22.0, 15.0, 24), main.lightened(0.18), 3.6)
		match style:
			ItemArtEntry.Style.PLATED:
				painter.dot(knee + Vector2(-12, 0), 2.4, palette.dark)
				painter.dot(knee + Vector2(12, 0), 2.4, palette.dark)
				painter.line(
					Vector2(side * 10.0, -36), Vector2(side * 46.0, -36), palette.dark, 2.2
				)
			ItemArtEntry.Style.GRIM:
				painter.dot(knee, 4.0, palette.accent)
				painter.line(
					Vector2(side * 10.0, -36), Vector2(side * 46.0, -36), palette.dark, 2.2
				)
			_:
				painter.line(knee + Vector2(-12, 3), knee + Vector2(12, 3), palette.dark, 2.0)


static func _cloth_details(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	for side: float in [-1.0, 1.0]:
		painter.line(Vector2(side * 30.0, -66), Vector2(side * 33.0, 64), palette.dark, 2.2)
		painter.line(Vector2(side * 14.0, -10), Vector2(side * 20.0, 30), palette.dark, 1.8)
		var cuff := Rect2(-54, 72, 47, 13) if side < 0.0 else Rect2(7, 72, 47, 13)
		painter.shape(ItemArtShapes.rounded_rect(cuff, 3.0), palette.dark, 2.0)
		painter.line(Vector2(side * 11.0, 74.5), Vector2(side * 50.0, 74.5), palette.trim, 2.0)
		var patch := Vector2(side * 30.0, 14.0)
		var sign := ItemArtShapes.star(patch, 9.0, 3.6, 4)
		sign.append(sign[0])
		painter.polyline(sign, palette.trim, 1.8)
		painter.dot(patch, 2.6, palette.accent)


## Zwei Schulterstücke, verbunden durch einen Riemen mit Schließe.
static func shoulders(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	var main := palette.main
	painter.bar(Vector2(-32, 3), Vector2(32, 3), ItemArtPalette.LEATHER.lightened(0.1), 10.0, 2.0)
	painter.shape(ItemArtShapes.circle(Vector2(0, 3), 9.5, 18), palette.trim, 2.2)
	painter.dot(Vector2(0, 3), 4.0, palette.accent)
	for side: float in [-1.0, 1.0]:
		# Drei Schienen wie Schuppen: außen die unterste, zum Hals hin die oberste.
		var outer_lame := _pts([70, -13, 82, -6, 88, 7, 87, 20, 68, 21])
		var middle_lame := _pts([50, -23, 68, -20, 77, -8, 78, 21, 48, 21])
		var inner_lame := _pts([26, -6, 36, -21, 51, -24, 60, -15, 60, 21, 27, 19])
		if side < 0.0:
			outer_lame = ItemArtShapes.flipped(outer_lame)
			middle_lame = ItemArtShapes.flipped(middle_lame)
			inner_lame = ItemArtShapes.flipped(inner_lame)
		painter.shape(ItemArtShapes.smooth(outer_lame, 4), main.darkened(0.12), 3.6)
		painter.shape(ItemArtShapes.smooth(middle_lame, 4), main, 4.0)
		painter.shape(ItemArtShapes.smooth(inner_lame, 4), main.lightened(0.12), 4.6)
		painter.line(Vector2(side * 30.0, -4.0), Vector2(side * 30.0, 17.0), palette.trim, 2.6)
		var boss := Vector2(side * 45.0, -3.0)
		match style:
			ItemArtEntry.Style.PLATED:
				for rivet_x: float in [42.0, 68.0, 84.0]:
					painter.dot(Vector2(side * rivet_x, 16.0), 2.4, palette.dark)
			ItemArtEntry.Style.ARCANE:
				painter.shape(ItemArtShapes.circle(boss, 7.0, 16), palette.trim, 1.6)
				painter.dot(boss, 3.6, palette.accent)
			ItemArtEntry.Style.GRIM:
				var spike := _pts([40, -19, 46, -27, 52, -20])
				if side < 0.0:
					spike = ItemArtShapes.flipped(spike)
				painter.shape(spike, palette.light, 1.0)
				painter.dot(boss, 4.0, palette.accent)
			_:
				painter.line(boss + Vector2(-7, 8), boss + Vector2(7, 8), palette.dark, 2.2)
