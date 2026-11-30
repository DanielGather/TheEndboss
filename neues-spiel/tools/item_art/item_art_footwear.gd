class_name ItemArtFootwear
extends RefCounted
## Stiefel (L-Form: Schaft in der oberen linken Zelle, Fuß über die untere Reihe; Vorbild: CFBTS
## `ItemIcons._boots`) und das flache Schuhpaar über zwei Zellen nebeneinander.
## Die obere rechte Zelle der Stiefel bleibt leer: Dort darf nichts hineinragen.


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func boots(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style
) -> void:
	var main := palette.main
	var outline := _pts(
		[-50, -48, -15, -48, -15, 7, 14, 14, 40, 22, 51, 35, 52, 47, -42, 49, -50, 40]
	)
	painter.shape(ItemArtShapes.smooth(outline, 5), main, 5.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-55, 46, 111, 11), 3.0), palette.dark, 2.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-55, 51, 24, 6), 2.0), palette.dark, 0.0)
	var cuff_color := main.lightened(0.14) if style != ItemArtEntry.Style.ARCANE else palette.dark
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-55, -58, 46, 16), 4.0), cuff_color, 2.6)
	painter.line(Vector2(-51, -41), Vector2(-13, -41), palette.trim, 2.2)
	match style:
		ItemArtEntry.Style.PLAIN:
			for index in 3:
				var lace_y := -28.0 + index * 13.0
				painter.line(Vector2(-30, lace_y), Vector2(-17, lace_y + 4), palette.dark, 2.2)
			painter.line(Vector2(-48, 18), Vector2(-20, 22), palette.dark, 2.0)
		ItemArtEntry.Style.PLATED:
			_toe_cap(painter, main.lightened(0.16))
			painter.shape(
				ItemArtShapes.rounded_rect(Rect2(-47, -34, 27, 36), 5.0), main.lightened(0.12), 2.4
			)
			painter.line(Vector2(-48, 14), Vector2(-16, 14), palette.dark, 2.2)
		ItemArtEntry.Style.ARCANE:
			painter.polyline(_closed_star(Vector2(-33, -14), 9.0, 3.8), palette.trim, 1.8)
			painter.dot(Vector2(-33, -14), 2.6, palette.accent)
			painter.line(Vector2(-48, 16), Vector2(-16, 16), palette.trim, 2.0)
			painter.line(Vector2(20, 27), Vector2(48, 40), palette.trim, 2.0)
		ItemArtEntry.Style.GRIM:
			_toe_cap(painter, main.lightened(0.16))
			for index in 3:
				var lame_y := -28.0 + index * 15.0
				painter.line(Vector2(-49, lame_y), Vector2(-16, lame_y), palette.dark, 2.4)
				painter.line(
					Vector2(-49, lame_y + 2.4), Vector2(-16, lame_y + 2.4), palette.light, 1.0
				)
			painter.dot(Vector2(-33, 22), 3.4, palette.accent)


## Zwei flache Schuhe von der Seite, Spitze nach rechts.
static func shoes(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	for offset_x: float in [-31.5, 31.5]:
		painter.push_offset(Vector2(offset_x, 0.0))
		var outline := _pts([-25, -22, -7, -24, -1, -6, 13, -2, 24, 9, 25, 19, -20, 20, -26, 12])
		painter.shape(ItemArtShapes.smooth(outline, 5), palette.main, 4.0)
		painter.shape(ItemArtShapes.rounded_rect(Rect2(-28, 17, 55, 9), 3.0), palette.dark, 1.6)
		painter.fill(ItemArtShapes.ellipse(Vector2(-16, -21), 9.0, 3.6), ItemArtPalette.VOID)
		painter.polyline(
			ItemArtShapes.arc(Vector2(-16, -21), 10.0, 4.6, 0.1, PI - 0.1, 10), palette.trim, 1.8
		)
		painter.line(Vector2(-2, -2), Vector2(8, 6), palette.trim, 1.8)
		painter.dot(Vector2(-12, -4), 2.6, palette.accent)
		painter.pop()


static func _toe_cap(painter: ItemArtPainter, color: Color) -> void:
	var cap := _pts([28, 21, 41, 24, 51, 36, 52, 45, 27, 45])
	painter.shape(ItemArtShapes.smooth(cap, 4), color, 2.4)


static func _closed_star(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var points := ItemArtShapes.star(center, outer, inner, 4)
	points.append(points[0])
	return points
