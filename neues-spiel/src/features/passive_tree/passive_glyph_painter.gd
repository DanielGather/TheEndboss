class_name PassiveGlyphPainter
extends RefCounted
## Zeichnet die Zeichen der Schlüsselknoten (PRD Berufungen und Passivbaum 5.9, Etappe 8): je
## `PassiveKeystoneDef.Glyph` ein paar Linien in Einheiten von -1 bis 1 (y nach unten), mit einem
## dunklen Rand darunter, damit das Zeichen auf jedem Kern lesbar bleibt. Reine Form; Farben, Größe
## und Strichbreite kommen vom Aufrufer (`PassiveTreeUiConfig`).

## Punkte eines Kreises oder Bogens im Zeichen.
const ARC_POINTS: int = 20


## Zeichnet das Zeichen um `center` mit dem halben Durchmesser `extent` (in Pixeln).
static func draw(
	canvas: CanvasItem,
	glyph: PassiveKeystoneDef.Glyph,
	center: Vector2,
	extent: float,
	color: Color,
	shadow: Color,
	width: float
) -> void:
	var strokes := get_strokes(glyph)
	var dots := get_dots(glyph)
	for pass_index in 2:
		var pass_color := shadow if pass_index == 0 else color
		var pass_width := width * 2.2 if pass_index == 0 else width
		for stroke in strokes:
			var points := PackedVector2Array()
			for point in stroke:
				points.append(center + point * extent)
			canvas.draw_polyline(points, pass_color, pass_width, true)
		for dot in dots:
			var dot_radius := dot.z * extent + (width * 0.6 if pass_index == 0 else 0.0)
			canvas.draw_circle(center + Vector2(dot.x, dot.y) * extent, dot_radius, pass_color)


## Die Linien eines Zeichens (je eine Polylinie in Einheiten).
static func get_strokes(glyph: PassiveKeystoneDef.Glyph) -> Array[PackedVector2Array]:
	match glyph:
		PassiveKeystoneDef.Glyph.GLASS:
			return [
				_line([Vector2(0, -0.9), Vector2(0.6, 0), Vector2(0, 0.9), Vector2(-0.6, 0)], true),
				_line(
					[
						Vector2(0.1, -0.55),
						Vector2(-0.1, -0.1),
						Vector2(0.12, 0.15),
						Vector2(-0.05, 0.5)
					]
				),
			]
		PassiveKeystoneDef.Glyph.BLINK:
			return [
				_line([Vector2(-0.2, 0), Vector2(0.8, 0)]),
				_line([Vector2(0.4, -0.4), Vector2(0.8, 0), Vector2(0.4, 0.4)]),
				_line([Vector2(-0.9, 0), Vector2(-0.72, 0)]),
				_line([Vector2(-0.58, 0), Vector2(-0.38, 0)]),
			]
		PassiveKeystoneDef.Glyph.CROSSHAIR:
			return [
				_arc(Vector2.ZERO, 0.55, 0.0, TAU),
				_line([Vector2(0, -0.95), Vector2(0, -0.3)]),
				_line([Vector2(0, 0.3), Vector2(0, 0.95)]),
				_line([Vector2(-0.95, 0), Vector2(-0.3, 0)]),
				_line([Vector2(0.3, 0), Vector2(0.95, 0)]),
			]
		PassiveKeystoneDef.Glyph.WAVES:
			return [_wave(-0.5), _wave(0.0), _wave(0.5)]
		PassiveKeystoneDef.Glyph.CHEVRONS:
			return [
				_line([Vector2(-0.7, -0.6), Vector2(-0.1, 0), Vector2(-0.7, 0.6)]),
				_line([Vector2(0.0, -0.6), Vector2(0.6, 0), Vector2(0.0, 0.6)]),
			]
		PassiveKeystoneDef.Glyph.SWIRL:
			return [_spiral()]
		PassiveKeystoneDef.Glyph.DROP_PLUS:
			return [
				_drop(),
				_line([Vector2(-0.25, 0.3), Vector2(0.25, 0.3)]),
				_line([Vector2(0, 0.05), Vector2(0, 0.55)]),
			]
		PassiveKeystoneDef.Glyph.SHIELD:
			return [
				_line(
					[
						Vector2(-0.65, -0.7),
						Vector2(0, -0.9),
						Vector2(0.65, -0.7),
						Vector2(0.6, 0.1),
						Vector2(0, 0.9),
						Vector2(-0.6, 0.1),
					],
					true
				),
				_line([Vector2(0, -0.6), Vector2(0, 0.55)]),
			]
		PassiveKeystoneDef.Glyph.DROP_TOLL:
			return [_drop(), _line([Vector2(-0.25, 0.3), Vector2(0.25, 0.3)])]
		PassiveKeystoneDef.Glyph.FLAME:
			return [
				_line(
					[
						Vector2(0, 0.85),
						Vector2(-0.55, 0.35),
						Vector2(-0.45, -0.15),
						Vector2(-0.2, 0.05),
						Vector2(-0.15, -0.55),
						Vector2(0.1, -0.9),
						Vector2(0.2, -0.35),
						Vector2(0.45, -0.45),
						Vector2(0.55, 0.3),
					],
					true
				),
			]
		PassiveKeystoneDef.Glyph.SNOWFLAKE:
			return _snowflake()
		PassiveKeystoneDef.Glyph.ECHO:
			return [
				_arc(Vector2(-0.55, 0), 0.6, -0.9, 0.9),
				_arc(Vector2(-0.55, 0), 1.15, -0.75, 0.75),
			]
		PassiveKeystoneDef.Glyph.TRIAD:
			return [_line([Vector2(0, -0.65), Vector2(0.6, 0.45), Vector2(-0.6, 0.45)], true)]
		PassiveKeystoneDef.Glyph.ANCHOR:
			return [_arc(Vector2.ZERO, 0.85, 0.0, TAU), _arc(Vector2.ZERO, 0.45, 0.0, TAU)]
		PassiveKeystoneDef.Glyph.EMPTY_SLOTS:
			return [_square(-0.6), _square(0.0), _square(0.6)]
		PassiveKeystoneDef.Glyph.ABYSS:
			return [
				_line([Vector2(-0.9, -0.4), Vector2(0.1, -0.4), Vector2(0.1, 0.9)]),
				_line([Vector2(0.55, -0.6), Vector2(0.55, 0.5)]),
				_line([Vector2(0.35, 0.25), Vector2(0.55, 0.5), Vector2(0.75, 0.25)]),
			]
		PassiveKeystoneDef.Glyph.GHOST:
			var body := _arc(Vector2(0, -0.15), 0.6, PI, TAU)
			(
				body
				. append_array(
					PackedVector2Array(
						[
							Vector2(0.6, 0.75),
							Vector2(0.3, 0.5),
							Vector2(0, 0.75),
							Vector2(-0.3, 0.5),
							Vector2(-0.6, 0.75),
							Vector2(-0.6, -0.15),
						]
					)
				)
			)
			return [body]
		PassiveKeystoneDef.Glyph.HERD:
			return [_line([Vector2(-0.6, 0.2), Vector2(0, -0.25), Vector2(0.6, 0.2)])]
	return []


## Gefüllte Punkte eines Zeichens: x, y und Radius in Einheiten.
static func get_dots(glyph: PassiveKeystoneDef.Glyph) -> Array[Vector3]:
	match glyph:
		PassiveKeystoneDef.Glyph.ECHO:
			return [Vector3(-0.55, 0, 0.16)]
		PassiveKeystoneDef.Glyph.TRIAD:
			return [Vector3(0, -0.65, 0.2), Vector3(0.6, 0.45, 0.2), Vector3(-0.6, 0.45, 0.2)]
		PassiveKeystoneDef.Glyph.ANCHOR:
			return [Vector3(0, 0, 0.15)]
		PassiveKeystoneDef.Glyph.GHOST:
			return [Vector3(-0.22, -0.15, 0.1), Vector3(0.22, -0.15, 0.1)]
		PassiveKeystoneDef.Glyph.HERD:
			return [
				Vector3(0, -0.62, 0.24),
				Vector3(-0.62, 0.6, 0.15),
				Vector3(0, 0.6, 0.15),
				Vector3(0.62, 0.6, 0.15),
			]
	return []


static func _line(points: Array[Vector2], is_closed: bool = false) -> PackedVector2Array:
	var line := PackedVector2Array(points)
	if is_closed:
		line.append(points[0])
	return line


static func _arc(center: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in ARC_POINTS + 1:
		points.append(
			center + Vector2.from_angle(lerpf(from, to, float(index) / ARC_POINTS)) * radius
		)
	return points


static func _wave(height: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in ARC_POINTS + 1:
		var share := float(index) / ARC_POINTS
		points.append(Vector2(lerpf(-0.8, 0.8, share), height + sin(share * TAU) * 0.15))
	return points


static func _spiral() -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := ARC_POINTS * 2
	for index in steps + 1:
		var share := float(index) / steps
		points.append(Vector2.from_angle(share * TAU * 1.75) * lerpf(0.85, 0.12, share))
	return points


## Ein Tropfen: oben spitz, unten rund.
static func _drop() -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(0, -0.9)])
	points.append_array(_arc(Vector2(0, 0.3), 0.55, -PI * 0.2, PI * 1.2))
	points.append(Vector2(0, -0.9))
	return points


static func _square(center_x: float) -> PackedVector2Array:
	var half := 0.2
	return _line(
		[
			Vector2(center_x - half, -half),
			Vector2(center_x + half, -half),
			Vector2(center_x + half, half),
			Vector2(center_x - half, half),
		],
		true
	)


## Drei Linien durch die Mitte, jede mit kleinen Ästen an beiden Enden.
static func _snowflake() -> Array[PackedVector2Array]:
	var strokes: Array[PackedVector2Array] = []
	for index in 3:
		var direction := Vector2.from_angle(PI / 2.0 + PI * index / 3.0)
		strokes.append(PackedVector2Array([direction * 0.9, -direction * 0.9]))
		for end_sign: float in [1.0, -1.0]:
			var tip := direction * 0.6 * end_sign
			var branch := direction * 0.3 * end_sign
			strokes.append(
				PackedVector2Array([tip + branch.rotated(0.8), tip, tip + branch.rotated(-0.8)])
			)
	return strokes
