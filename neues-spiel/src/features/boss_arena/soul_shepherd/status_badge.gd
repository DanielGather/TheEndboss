class_name StatusBadge
extends RefCounted
## Ein rundes Symbol mit Zahl (Seelenhunger am Boss, Seelenbrand an der Figur, PRD
## Boss3_Seelenhirte, Abschnitt 9.9): gefüllter Kreis, äußerer Ring zur besseren Erkennung und eine
## Zahl genau in der Mitte. Die Zahl wird gezeichnet, nicht als `Label`: Ihr Kasten (Breite aus der
## gemessenen Zeichenkette, Höhe von der Oberlänge bis zur Unterlänge der Schrift) liegt so genau
## auf der Kreismitte, unabhängig von Mindestgrößen und Zeilenabständen eines `Label`.


## Zeichnet Kreis, Ring und Zahl auf `canvas` um `center`.
static func draw(
	canvas: CanvasItem,
	look: StatusLook,
	center: Vector2,
	radius: float,
	fill_color: Color,
	ring_color: Color,
	text: String
) -> void:
	# Füllung und Ring sind geglättet; der Ring liegt mittig auf der Kante der Füllung, damit
	# zwischen beiden keine Lücke durchscheint.
	canvas.draw_circle(center, radius, fill_color, true, -1.0, true)
	canvas.draw_arc(
		center, radius, 0.0, TAU, look.badge_ring_points, ring_color, look.badge_ring_width, true
	)
	var font := look.badge_font
	var size := look.badge_font_size_px
	var rect := text_rect(font, size, text, center)
	var baseline := Vector2(rect.position.x, rect.position.y + font.get_ascent(size))
	canvas.draw_string(
		font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, look.badge_font_color
	)


## Der Kasten der Zahl, mittig auf `center`: so breit wie die Zeichenkette, so hoch wie Ober- plus
## Unterlänge der Schrift.
static func text_rect(font: Font, font_size: int, text: String, center: Vector2) -> Rect2:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var height := font.get_ascent(font_size) + font.get_descent(font_size)
	return Rect2(center - Vector2(width, height) / 2.0, Vector2(width, height))
