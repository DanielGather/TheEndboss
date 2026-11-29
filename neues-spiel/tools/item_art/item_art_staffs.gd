class_name ItemArtStaffs
extends RefCounted
## Die Stäbe, aufrecht mit dem Kopf oben (Vorbild: CFBTS `WeaponParts` `wand`, `staff` und
## `skull_staff`, dort schräg). Jeder Stab hat einen eigenen Kopf in der obersten Zelle, an dem
## man seine Eigenschaft erkennt: Buch (Lehrmeister), Stimmgabel (Resonanz), drei Kristalle
## (Salve), Linse (Brennglas), Schädel mit Hörnern über drei Zellen (Knochenzepter).

const CELL: float = 64.0
const SHAFT_WIDTH: float = 11.0
const PAGE: Color = Color(0.93, 0.88, 0.74)


static func _pts(values: PackedFloat32Array) -> PackedVector2Array:
	return ItemArtShapes.pts(values)


static func staff(
	painter: ItemArtPainter, palette: ItemArtPalette, motif: ItemArtEntry.Motif, row_count: int
) -> void:
	var half_height := row_count * CELL * 0.5
	if motif == ItemArtEntry.Motif.STAFF_SKULL:
		_skull_staff(painter, palette, half_height)
		return
	var head := Vector2(0.0, -half_height + CELL * 0.5)
	var shaft_color := palette.main
	_shaft(painter, palette, shaft_color, head.y + 16.0, half_height - 13.0)
	painter.push_offset(head)
	match motif:
		ItemArtEntry.Motif.STAFF_BOOK:
			_book_head(painter, palette)
		ItemArtEntry.Motif.STAFF_TUNING_FORK:
			_tuning_fork_head(painter, palette)
		ItemArtEntry.Motif.STAFF_CRYSTALS:
			_crystal_head(painter, palette)
		ItemArtEntry.Motif.STAFF_LENS:
			_lens_head(painter, palette)
		_:
			_plain_head(painter, palette)
	painter.pop()


## Schaft mit Griffwicklung in der Mitte und Kappe am Fuß.
static func _shaft(
	painter: ItemArtPainter, palette: ItemArtPalette, color: Color, top_y: float, bottom_y: float
) -> void:
	painter.bar(Vector2(0, top_y), Vector2(0, bottom_y), color, SHAFT_WIDTH, 2.4)
	var grip_top := lerpf(top_y, bottom_y, 0.42)
	var grip := Rect2(-SHAFT_WIDTH * 0.5 - 1.5, grip_top, SHAFT_WIDTH + 3.0, 34.0)
	painter.shape(ItemArtShapes.rounded_rect(grip, 3.0), ItemArtPalette.LEATHER, 1.6)
	for index in 4:
		var wrap_y := grip_top + 5.0 + index * 8.0
		painter.line(
			Vector2(-5.5, wrap_y + 3.0),
			Vector2(5.5, wrap_y),
			ItemArtPalette.LEATHER.lightened(0.3),
			1.6
		)
	var cap := Rect2(-SHAFT_WIDTH * 0.5 - 2.0, bottom_y - 9.0, SHAFT_WIDTH + 4.0, 11.0)
	painter.shape(ItemArtShapes.rounded_rect(cap, 3.0), palette.trim, 1.4)


## Manschette, auf der der Kopf sitzt.
static func _collar(painter: ItemArtPainter, palette: ItemArtPalette, center_y: float) -> void:
	var collar := Rect2(-9.0, center_y - 4.5, 18.0, 9.0)
	painter.shape(ItemArtShapes.rounded_rect(collar, 3.0), palette.trim, 1.4)


## Lehrlingsstab: ein Astknauf mit Stoffwicklung, sonst nichts.
static func _plain_head(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	painter.bar(Vector2(0, 20), Vector2(0, -6), palette.main, SHAFT_WIDTH, 2.4)
	var knob := _pts([-3, -27, 9, -24, 14, -13, 10, -2, -2, 1, -12, -5, -14, -16])
	painter.shape(ItemArtShapes.smooth(knob, 5), palette.main.lightened(0.1), 3.6)
	painter.polyline(
		ItemArtShapes.arc(Vector2(0, -13), 5.5, 5.5, PI * 0.2, PI * 1.5, 10), palette.dark, 1.8
	)
	painter.shape(_pts([-6, 12, -15, 30, -6, 26]), PAGE.darkened(0.2), 1.4)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-8, 6, 16, 9), 3.0), PAGE.darkened(0.1), 1.6)


## Kupferstab: ein aufgeschlagenes Buch als Knauf.
static func _book_head(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	_collar(painter, palette, 22.0)
	painter.shape(_pts([-26, -19, 0, -11, 26, -19, 26, 13, 0, 21, -26, 13]), palette.main, 2.4)
	painter.shape(_pts([-23, -24, -1.5, -16, -1.5, 14, -23, 6]), PAGE, 2.0)
	painter.shape(_pts([23, -24, 1.5, -16, 1.5, 14, 23, 6]), PAGE.darkened(0.06), 2.0)
	var ink := palette.dark.darkened(0.2)
	for index in 3:
		var line_y := -15.0 + index * 7.0
		painter.line(Vector2(-19, line_y), Vector2(-6, line_y + 4.5), ink, 1.5)
		painter.line(Vector2(19, line_y), Vector2(6, line_y + 4.5), ink, 1.5)
	painter.shape(_pts([-2.5, 12, 2.5, 12, 2.5, 27, 0, 23, -2.5, 27]), palette.accent, 0.8)


## Eisenstab der Resonanz: eine Stimmgabel, daneben Schwingungslinien.
static func _tuning_fork_head(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	_collar(painter, palette, 23.0)
	var fork := _pts(
		[
			-17,
			-27,
			-8,
			-27,
			-8,
			0,
			-4,
			6,
			4,
			6,
			8,
			0,
			8,
			-27,
			17,
			-27,
			17,
			5,
			9,
			16,
			4,
			18,
			4,
			22,
			-4,
			22,
			-4,
			18,
			-9,
			16,
			-17,
			5
		]
	)
	painter.shape(fork, palette.light, 2.6)
	for side: float in [-1.0, 1.0]:
		for ring in 2:
			var radius := 5.0 + ring * 4.5
			var wave := ItemArtShapes.arc(
				Vector2(side * 16.0, -17.0), radius * side, radius, -PI * 0.3, PI * 0.3, 8
			)
			painter.edged_polyline(wave, palette.accent, 1.6)


## Eisenstab der Salve: drei Kristalle im Fächer.
static func _crystal_head(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	for turn: float in [-0.62, 0.62, 0.0]:
		var is_center := is_zero_approx(turn)
		var origin := Vector2(signf(turn) * 5.0, 14.0 if is_center else 16.0)
		painter.push(Transform2D(turn, origin))
		var tip_y := -41.0 if is_center else -33.0
		var crystal := _pts([0, tip_y, 8, tip_y + 14.0, 5, 0, -5, 0, -8, tip_y + 14.0])
		painter.shape(crystal, palette.accent, 2.6)
		painter.line(
			Vector2(-2.5, tip_y + 13.0), Vector2(-2.0, -5.0), palette.accent.lightened(0.6), 1.5
		)
		painter.pop()
	painter.shape(_pts([-12, 11, 12, 11, 8, 23, -8, 23]), palette.trim, 1.6)


## Stab des Hexers: eine Linse im Reif, wie ein Brennglas.
static func _lens_head(painter: ItemArtPainter, palette: ItemArtPalette) -> void:
	_collar(painter, palette, 24.0)
	var center := Vector2(0, -3)
	painter.shape(ItemArtShapes.circle(center, 24.0, 32), palette.trim, 2.6)
	painter.fill(ItemArtShapes.circle(center, 18.6, 32), ItemArtPainter.OUTLINE)
	painter.fill(ItemArtShapes.circle(center, 17.0, 32), Color(palette.accent.darkened(0.25), 0.9))
	painter.fill(
		ItemArtShapes.circle(center + Vector2(1.5, 2.0), 13.0, 28), Color(palette.accent, 0.95)
	)
	painter.fill(
		ItemArtShapes.arc_band(center, 11.0, 14.5, PI * 1.05, PI * 1.5, 10),
		palette.accent.lightened(0.7)
	)
	painter.dot(center + Vector2(5.0, 6.0), 2.6, palette.accent.lightened(0.75))
	for prong: float in [-PI * 0.25, -PI * 0.75]:
		var direction := Vector2.RIGHT.rotated(prong)
		painter.shape(ItemArtShapes.circle(center + direction * 24.0, 3.6, 12), palette.main, 1.0)


## Knochenzepter (T-Form): Schädel mit Hörnern über die drei oberen Zellen, der Schaft in der
## mittleren Spalte. Die Zellen links und rechts des Schafts bleiben leer.
static func _skull_staff(
	painter: ItemArtPainter, palette: ItemArtPalette, half_height: float
) -> void:
	var top := -half_height
	var bone := ItemArtPalette.BONE
	_shaft(painter, palette, palette.main, top + 56.0, half_height - 13.0)
	for index in 3:
		var knot_y := top + 78.0 + index * 62.0
		var knot := Rect2(-8.5, knot_y, 17.0, 8.0)
		painter.shape(ItemArtShapes.rounded_rect(knot, 3.0), bone.darkened(0.12), 1.4)
	painter.push_offset(Vector2(0.0, top))
	for side: float in [-1.0, 1.0]:
		var horn := _pts([18, 28, 40, 31, 60, 27, 76, 16, 90, 5, 86, 26, 72, 42, 46, 50, 18, 46])
		if side < 0.0:
			horn = ItemArtShapes.flipped(horn)
		painter.shape(ItemArtShapes.smooth(horn, 4), palette.main.lightened(0.12), 3.6)
		for ridge in 3:
			var ridge_x := side * (38.0 + ridge * 14.0)
			var ridge_top := 32.0 - ridge * 5.0
			painter.line(
				Vector2(ridge_x, ridge_top),
				Vector2(ridge_x - side * 3.0, ridge_top + 15.0),
				palette.dark,
				1.8
			)
	var cranium := ItemArtShapes.mirrored(_pts([0, 5, 17, 8, 27, 20, 27, 35, 19, 45, 15, 52]))
	painter.shape(ItemArtShapes.smooth(cranium, 5), bone, 4.0)
	painter.shape(ItemArtShapes.rounded_rect(Rect2(-13, 46, 26, 14), 4.0), bone.darkened(0.06), 2.0)
	for side: float in [-1.0, 1.0]:
		painter.fill(
			ItemArtShapes.ellipse(Vector2(side * 11.0, 29.0), 7.0, 8.0), ItemArtPalette.VOID
		)
		painter.glow(Vector2(side * 11.0, 30.0), 6.0, Color(palette.accent, 0.9), 14)
		painter.dot(Vector2(side * 11.0, 30.0), 2.2, palette.accent.lightened(0.5))
	painter.fill(_pts([0, 38, 3.5, 45, -3.5, 45]), ItemArtPalette.VOID)
	for index in 4:
		var tooth_x := -7.5 + index * 5.0
		painter.line(Vector2(tooth_x, 50), Vector2(tooth_x, 58), ItemArtPalette.VOID, 1.4)
	painter.pop()
