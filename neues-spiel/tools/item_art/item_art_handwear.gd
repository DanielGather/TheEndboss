class_name ItemArtHandwear
extends RefCounted
## Handschuhe und Klauen über 2x2 Zellen (Vorbild: CFBTS `ItemIcons._gloves`, hier mit einzelnen
## Fingern): ein Handschuh von hinten, Finger nach oben, Daumen rechts, Stulpe unten.

const FINGER_RADIUS: float = 8.5
const FINGER_XS: Array[float] = [-36.0, -18.0, 0.0, 18.0]
const FINGER_TOPS: Array[float] = [-34.0, -46.0, -50.0, -44.0]
const CLAW_FINGER_TOPS: Array[float] = [-20.0, -26.0, -28.0, -24.0]
const CLAW_LENGTH: float = 30.0


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func gloves(
	painter: ItemArtPainter, palette: ItemArtPalette, style: ItemArtEntry.Style, is_clawed: bool
) -> void:
	var main := palette.main
	var tops := CLAW_FINGER_TOPS if is_clawed else FINGER_TOPS
	for index in FINGER_XS.size():
		var tip := Vector2(FINGER_XS[index], tops[index])
		if is_clawed:
			_claw(painter, tip, Vector2(1.5, -CLAW_LENGTH))
		var finger := ItemArtShapes.capsule(Vector2(tip.x, -2.0), tip, FINGER_RADIUS)
		painter.shape(finger, main, 3.0)
		painter.line(tip + Vector2(-5.5, 13.0), tip + Vector2(5.5, 13.0), palette.dark, 1.8)
	var thumb_tip := Vector2(46, -12) if is_clawed else Vector2(47, -18)
	if is_clawed:
		_claw(painter, thumb_tip, Vector2(9.0, -22.0))
	painter.shape(ItemArtShapes.capsule(Vector2(28, 10), thumb_tip, 9.5, FINGER_RADIUS), main, 3.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-46, -14, 76, 46), 11.0), main, 5.0)
	painter.shape(_pts([-45, 28, 28, 28, 37, 56, -54, 56]), palette.dark.lightened(0.12), 3.6)
	painter.line(Vector2(-44, 34), Vector2(27, 34), palette.trim, 2.4)
	match style:
		ItemArtEntry.Style.PLAIN:
			painter.line(Vector2(-30, 2), Vector2(-26, 18), palette.dark, 2.0)
			painter.line(Vector2(-10, 0), Vector2(-9, 18), palette.dark, 2.0)
			painter.line(Vector2(10, 2), Vector2(8, 18), palette.dark, 2.0)
			painter.dot(Vector2(-8, 45), 3.0, palette.trim)
		ItemArtEntry.Style.PLATED:
			_knuckle_plate(painter, main.lightened(0.16))
			painter.shape(
				ItemArtShapes.rounded_rect(Rect2(-36, 4, 54, 18), 6.0), main.lightened(0.1), 2.4
			)
			for rivet_x: float in [-36.0, -9.0, 18.0]:
				painter.dot(Vector2(rivet_x, 46), 2.4, palette.light)
		ItemArtEntry.Style.ARCANE:
			var sign := ItemArtShapes.star(Vector2(-8, 8), 13.0, 5.0, 4)
			sign.append(sign[0])
			painter.polyline(sign, palette.trim, 2.0)
			painter.dot(Vector2(-8, 8), 3.6, palette.accent)
			painter.line(Vector2(-50, 50), Vector2(33, 50), palette.trim, 2.0)
		ItemArtEntry.Style.GRIM:
			_knuckle_plate(painter, main.lightened(0.16))
			for spike_x: float in [-36.0, -18.0, 0.0, 18.0]:
				painter.shape(
					_pts([spike_x - 5.0, -6, spike_x, -19, spike_x + 5.0, -6]), palette.light, 1.0
				)
			painter.shape(_pts([-8, 4, 1, 13, -8, 24, -17, 13]), palette.accent, 1.8)


static func _knuckle_plate(painter: ItemArtPainter, color: Color) -> void:
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-45, -13, 73, 13), 5.0), color, 2.0)


## Eine Kralle an einer Fingerspitze, `reach` zeigt von der Wurzel zur Spitze.
static func _claw(painter: ItemArtPainter, finger_tip: Vector2, reach: Vector2) -> void:
	var side := reach.orthogonal().normalized() * 6.0
	var root := finger_tip + reach.normalized() * 2.0
	var claw := PackedVector2Array([root - side, root + reach, root + side])
	painter.shape(claw, ItemArtPalette.BONE, 1.8)
