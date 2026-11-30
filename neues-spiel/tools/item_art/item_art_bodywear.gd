class_name ItemArtBodywear
extends RefCounted
## Brustteile über 2x3 Zellen (Vorbild: CFBTS `FigureParts.torso`, Robe und Platte): die Robe mit
## weiten Ärmeln und der Harnisch mit Schulterstücken und Schoßplatten.


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func robe(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	var cloth := palette.main
	for side: float in [-1.0, 1.0]:
		var sleeve := _pts([24, -80, 48, -66, 59, -8, 57, 12, 35, 8, 28, -36])
		if side < 0.0:
			sleeve = ItemArtShapes.flipped(sleeve)
		painter.shape(sleeve, cloth.darkened(0.12), 4.0)
		painter.line(Vector2(side * 37.0, 4.0), Vector2(side * 56.0, 7.0), palette.trim, 2.6)
	var body := ItemArtShapes.mirrored(
		_pts([12, -89, 30, -82, 33, -50, 29, -12, 37, 40, 45, 84, 0, 89])
	)
	painter.shape(ItemArtShapes.smooth(body, 5), cloth, 6.0)
	painter.fill(_pts([-6, -70, 6, -70, 10, 84, -10, 84]), palette.dark)
	painter.line(Vector2(-6, -70), Vector2(-10, 84), palette.trim, 1.6)
	painter.line(Vector2(6, -70), Vector2(10, 84), palette.trim, 1.6)
	painter.fill(_pts([-13, -89, 13, -89, 0, -64]), ItemArtPalette.VOID)
	painter.line(Vector2(-13, -88), Vector2(0, -64), palette.trim, 2.4)
	painter.line(Vector2(13, -88), Vector2(0, -64), palette.trim, 2.4)
	painter.polyline(_pts([-42, 78, -20, 83, 0, 85, 20, 83, 42, 78]), palette.trim, 2.6)
	painter.shape(
		ItemArtShapes.rounded_rect(Rect2(-33, -16, 66, 11), 4.0), palette.trim.darkened(0.2), 2.0
	)
	painter.shape(_pts([-4, -6, 4, -6, 9, 26, 2, 22, -3, 30]), palette.trim.darkened(0.2), 1.6)
	painter.shape(ItemArtShapes.circle(Vector2(0, -10.5), 7.0, 16), palette.trim, 1.8)
	painter.glow(Vector2(0, -42), 12.0, Color(palette.accent, 0.8), 16)
	painter.shape(_pts([0, -52, 8, -42, 0, -32, -8, -42]), palette.accent, 1.8)
	painter.line(Vector2(-22, 30), Vector2(-28, 76), palette.dark, 2.0)
	painter.line(Vector2(22, 30), Vector2(28, 76), palette.dark, 2.0)


static func cuirass(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	var metal := palette.main
	for index in range(2, -1, -1):
		var lame_y := 48.0 + index * 12.0
		var half_width := 32.0 + index * 5.0
		var lame_bottom := lame_y + 15.0
		var lame := _pts(
			[
				-half_width,
				lame_y,
				half_width,
				lame_y,
				half_width + 4.0,
				lame_bottom,
				-half_width - 4.0,
				lame_bottom
			]
		)
		painter.shape(lame, metal.darkened(0.06 * index), 2.6)
	var plate := ItemArtShapes.mirrored(
		_pts([14, -86, 34, -82, 52, -71, 51, -46, 41, -30, 45, 2, 41, 34, 31, 54, 0, 60])
	)
	painter.shape(ItemArtShapes.smooth(plate, 5), metal, 6.0)
	painter.fill(ItemArtShapes.ellipse(Vector2(0, -84), 14.0, 6.0), ItemArtPalette.VOID)
	painter.polyline(_pts([-36, -34, -20, -22, 0, -26, 20, -22, 36, -34]), palette.dark, 2.6)
	painter.line(Vector2(0, -78), Vector2(0, 30), palette.light, 2.6)
	for index in 2:
		var rib_y := -4.0 + index * 15.0
		painter.polyline(_pts([-30, rib_y, 0, rib_y + 7.0, 30, rib_y]), palette.dark, 2.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-40, 38, 80, 12), 4.0), palette.dark, 2.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-9, 35, 18, 18), 3.0), palette.trim, 1.8)
	for side: float in [-1.0, 1.0]:
		var pauldron := ItemArtShapes.ellipse(
			Vector2(side * 41.0, -70.0), 17.0, 13.0, 22, side * 0.3
		)
		painter.shape(pauldron, metal.lightened(0.12), 3.6)
		painter.shape(
			_pts([side * 44.0, -80, side * 55.0, -88, side * 52.0, -74]), palette.light, 1.0
		)
	painter.glow(Vector2(0, -50), 12.0, Color(palette.accent, 0.8), 16)
	painter.shape(_pts([0, -62, 9, -50, 0, -38, -9, -50]), palette.accent, 1.8)
