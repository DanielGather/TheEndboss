class_name ItemArtRunes
extends RefCounted
## Runen in einer Zelle (Vorbild: CFBTS `ItemIcons._rune`). Fertigkeits-Runen sind runde Steine,
## Unterstützungs-Runen eckige mit farbigem Rand; so unterscheidet man sie auch ohne Farbe.
## Die Stufe einer Unterstützungs-Rune zeigen 1 bis 3 Kerben im unteren Rand.

const INK: Color = Color(1.0, 0.94, 0.74)
const FACE: Color = Color(0.13, 0.12, 0.17)
const NOTCH_SPACING: float = 13.0


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func skill_rune(painter: ItemArtPainter, stone: Color, glyph_id: String) -> void:
	painter.glow(Vector2.ZERO, 30.0, Color(stone.lightened(0.2), 0.45))
	var pebble := _pts([-22, -16, -9, -25, 10, -25, 23, -12, 24, 9, 11, 24, -10, 25, -24, 10])
	painter.shape(ItemArtShapes.smooth(pebble, 6), stone, 5.0)
	painter.fill(ItemArtShapes.circle(Vector2(0, 0.5), 17.5, 28), stone.darkened(0.45))
	ItemArtRuneGlyphs.paint(painter, glyph_id, INK, 1.0)


static func support_rune(
	painter: ItemArtPainter, tint: Color, glyph_id: String, level: int
) -> void:
	var slab := _pts([-18, -26, 18, -26, 26, -18, 26, 18, 18, 26, -18, 26, -26, 18, -26, -18])
	painter.shape(slab, tint, 4.0)
	painter.fill(
		_pts([-14, -20, 14, -20, 20, -14, 20, 13, 14, 19, -14, 19, -20, 13, -20, -14]), FACE
	)
	ItemArtRuneGlyphs.paint(painter, glyph_id, INK, 0.84)
	for index in level:
		var notch_x := (float(index) - float(level - 1) * 0.5) * NOTCH_SPACING
		var notch := _pts([notch_x - 5.6, 27.8, notch_x, 17.5, notch_x + 5.6, 27.8])
		painter.fill(notch, ItemArtPainter.OUTLINE)
		painter.line(
			Vector2(notch_x - 4.2, 26.0), Vector2(notch_x, 18.6), tint.lightened(0.65), 1.4
		)
