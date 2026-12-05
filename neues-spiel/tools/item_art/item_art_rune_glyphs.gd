class_name ItemArtRuneGlyphs
extends RefCounted
## Das Zeichen jeder Rune (Vorbild: CFBTS `RuneGlyphs`). Eine Glyphe ist eine Liste von Strichen
## in einem Kasten von etwa 26 Einheiten. Jeder Strich ist eine Zahlenliste, die erste Zahl sagt,
## was er ist:
##   LINE, x, y, x, y, ...   eine Linie durch die Punkte
##   AREA, x, y, x, y, ...   eine gefüllte Fläche
##   RING, x, y, Radius      ein Ring
##   DOT, x, y, Radius       ein Punkt
## Die Glyphen für die Fertigkeits-Rune sowie für Mehrfachprojektile, Durchbohren und Schnelle
## Geschosse stammen aus CFBTS; Feuerring, Glutbersten, Schwere Glut und Schnellfeuer sind neu,
## ebenso Frostwechsel (Schneeflocke), Blitzwechsel (Blitz), Kettenblitz (springender Blitz) und
## Pulsschlag (Wellen um einen Kern), dazu Verzweigung (ein Strang, drei Äste), Gabelblitz (Blitz,
## der sich am Einschlag gabelt), Überspannung (steigender Zickzack mit Pfeil), Abpraller (Bahn, die
## an einer Wand umkehrt) und Zielsuche (gebogener Pfeil auf ein Ziel), dazu Sammellinse (Linse, die
## Strahlen bündelt), Ausdehnung (Ring mit Pfeilen nach außen), Verweilen (Flammen auf dem Boden),
## Pulsieren (Herzschlag) und Strudel (Spirale), dazu die Tausch-Runen Blutmagie (Blutstropfen),
## Sturmschritt (Pfeil mit Tempo-Strichen), Kalte Präzision (Fadenkreuz), Alles auf Krit (Stern)
## und Lebensquell (Quelle, die nach oben sprudelt).

const LINE: float = 0.0
const AREA: float = 1.0
const RING: float = 2.0
const DOT: float = 3.0
const EDGE: Color = Color(0.08, 0.06, 0.1, 0.9)


static func get_strokes(glyph_id: String) -> Array[PackedFloat32Array]:
	match glyph_id:
		"fireball":
			return [
				PackedFloat32Array(
					[
						AREA,
						4,
						-10.8,
						8.8,
						-3.6,
						11.2,
						3.6,
						7.6,
						9.6,
						0.4,
						9.6,
						-3.2,
						3.6,
						0.4,
						-2.4,
						2.8,
						-6
					]
				),
				PackedFloat32Array([LINE, -13, -6, -6, -6]),
				PackedFloat32Array([LINE, -13, 0, -8, 0]),
				PackedFloat32Array([LINE, -13, 6, -6, 6]),
			]
		"multi_projectile":
			return [
				PackedFloat32Array([LINE, -9.5, -8, 9.5, -8]),
				PackedFloat32Array([LINE, 4.8, -12.8, 9.5, -8, 4.8, -3.3]),
				PackedFloat32Array([LINE, -9.5, 0, 9.5, 0]),
				PackedFloat32Array([LINE, 4.8, -4.8, 9.5, 0, 4.8, 4.8]),
				PackedFloat32Array([LINE, -9.5, 8, 9.5, 8]),
				PackedFloat32Array([LINE, 4.8, 3.3, 9.5, 8, 4.8, 12.8]),
			]
		"pierce":
			return [
				PackedFloat32Array([LINE, -12, 0, 12, 0]),
				PackedFloat32Array([LINE, 6, -6, 12, 0, 6, 6]),
				PackedFloat32Array([LINE, -1, -10, -1, -3]),
				PackedFloat32Array([LINE, -1, 3, -1, 10]),
			]
		"swift_projectiles":
			return [
				PackedFloat32Array([LINE, -6, 0, 12, 0]),
				PackedFloat32Array([LINE, 7.5, -4.5, 12, 0, 7.5, 4.5]),
				PackedFloat32Array([LINE, -12, -6, -5, -6]),
				PackedFloat32Array([LINE, -12, 6, -5, 6]),
			]
		"fire_ring":
			return [
				PackedFloat32Array([RING, 0, 0, 5.5]),
				PackedFloat32Array([LINE, 9, 0, 13, 0]),
				PackedFloat32Array([LINE, 6.4, 6.4, 9.2, 9.2]),
				PackedFloat32Array([LINE, 0, 9, 0, 13]),
				PackedFloat32Array([LINE, -6.4, 6.4, -9.2, 9.2]),
				PackedFloat32Array([LINE, -9, 0, -13, 0]),
				PackedFloat32Array([LINE, -6.4, -6.4, -9.2, -9.2]),
				PackedFloat32Array([LINE, 0, -9, 0, -13]),
				PackedFloat32Array([LINE, 6.4, -6.4, 9.2, -9.2]),
			]
		"burst":
			return [
				PackedFloat32Array(
					[
						AREA,
						0.0,
						-13.0,
						2.0,
						-4.8,
						9.2,
						-9.2,
						4.8,
						-2.0,
						13.0,
						0.0,
						4.8,
						2.0,
						9.2,
						9.2,
						2.0,
						4.8,
						0.0,
						13.0,
						-2.0,
						4.8,
						-9.2,
						9.2,
						-4.8,
						2.0,
						-13.0,
						0.0,
						-4.8,
						-2.0,
						-9.2,
						-9.2,
						-2.0,
						-4.8
					]
				),
				PackedFloat32Array([DOT, 0, 0, 2.2]),
			]
		"heavy_ember":
			return [
				PackedFloat32Array(
					[
						AREA,
						0,
						-13,
						5,
						-6,
						7.5,
						1.5,
						3.8,
						7,
						-3.8,
						7,
						-7.5,
						1.5,
						-3.8,
						-4.8,
						-1.3,
						-8.5
					]
				),
				PackedFloat32Array([LINE, -10, 12, 10, 12]),
			]
		"rapid_fire":
			return [
				PackedFloat32Array([LINE, -12, -7, -5, 0, -12, 7]),
				PackedFloat32Array([LINE, -4, -7, 3, 0, -4, 7]),
				PackedFloat32Array([DOT, 10, 0, 3]),
			]
		"frost_conversion":
			return [
				PackedFloat32Array([LINE, 0, -12, 0, 12]),
				PackedFloat32Array([LINE, -10.4, -6, 10.4, 6]),
				PackedFloat32Array([LINE, -10.4, 6, 10.4, -6]),
				PackedFloat32Array([LINE, 3, -9.5, 0, -6.5, -3, -9.5]),
				PackedFloat32Array([LINE, 9.7, -2.2, 5.6, -3.2, 6.7, -7.3]),
				PackedFloat32Array([LINE, 6.7, 7.3, 5.6, 3.2, 9.7, 2.2]),
				PackedFloat32Array([LINE, -3, 9.5, 0, 6.5, 3, 9.5]),
				PackedFloat32Array([LINE, -9.7, 2.2, -5.6, 3.3, -6.7, 7.3]),
				PackedFloat32Array([LINE, -6.7, -7.3, -5.6, -3.3, -9.7, -2.2]),
			]
		"lightning_conversion":
			return [
				PackedFloat32Array([AREA, 2, -13, -8, 2, -1, 2, -4, 13, 8, -3, 1, -3, 5, -13]),
			]
		"chain_lightning":
			# Ein Blitz, der von Ziel zu Ziel springt: Zacken zwischen zwei Zielen.
			return [
				PackedFloat32Array([LINE, -10, -10, -1, -7, -6, -1, 5, -3, 0, 3, 10, 10]),
				PackedFloat32Array([DOT, -10, -10, 3.2]),
				PackedFloat32Array([DOT, 10, 10, 3.2]),
			]
		"pulse":
			# Ein Puls um die Figur: heller Kern, zwei Wellen nach außen.
			return [
				PackedFloat32Array([DOT, 0, 0, 3.5]),
				PackedFloat32Array([RING, 0, 0, 7.5]),
				PackedFloat32Array([RING, 0, 0, 12.5]),
			]
		"frost_lance":
			# Eine Eislanze schräg nach oben rechts, dahinter zwei abgesprungene Splitter.
			return [
				PackedFloat32Array([LINE, -11, 11, 3, -3]),
				PackedFloat32Array([AREA, 12, -12, 0, -6, 6, 0]),
				PackedFloat32Array([DOT, -8, 0, 2]),
				PackedFloat32Array([DOT, 0, 8, 2]),
			]
		"branching":
			return [
				PackedFloat32Array([LINE, -12, 0, -2, 0]),
				PackedFloat32Array([LINE, -2, 0, 9, -9]),
				PackedFloat32Array([LINE, -2, 0, 11, 0]),
				PackedFloat32Array([LINE, -2, 0, 9, 9]),
				PackedFloat32Array([DOT, 9, -9, 2.4]),
				PackedFloat32Array([DOT, 11, 0, 2.4]),
				PackedFloat32Array([DOT, 9, 9, 2.4]),
			]
		"fork_strike":
			return [
				PackedFloat32Array([LINE, -9, -12, -2, -7, -5, -3, 0, 0]),
				PackedFloat32Array([LINE, 0, 0, -4, 5, -10, 11]),
				PackedFloat32Array([LINE, 0, 0, 5, 4, 11, 11]),
				PackedFloat32Array([DOT, 0, 0, 3]),
			]
		"surge":
			return [
				PackedFloat32Array([LINE, -12, 10, -5, 2, -1, 6, 9, -6]),
				PackedFloat32Array([LINE, 2, -7, 10, -7, 10, 1]),
			]
		"ricochet":
			return [
				PackedFloat32Array([LINE, 11, -12, 11, 12]),
				PackedFloat32Array([LINE, -11, -9, 7, 0, -11, 9]),
				PackedFloat32Array([LINE, -6, 11, -11, 9, -8, 4]),
				PackedFloat32Array([DOT, -11, -9, 2.4]),
			]
		"lens":
			return [
				PackedFloat32Array([LINE, -6, -12, -2, -6, -1, 0, -2, 6, -6, 12]),
				PackedFloat32Array([LINE, -6, -12, -10, -6, -11, 0, -10, 6, -6, 12]),
				PackedFloat32Array([LINE, -1, -6, 10, 0]),
				PackedFloat32Array([LINE, -1, 0, 10, 0]),
				PackedFloat32Array([LINE, -1, 6, 10, 0]),
				PackedFloat32Array([DOT, 10, 0, 2.4]),
			]
		"expansion":
			return [
				PackedFloat32Array([DOT, 0, 0, 2.4]),
				PackedFloat32Array([RING, 0, 0, 6]),
				PackedFloat32Array([LINE, 9, 0, 13, 0]),
				PackedFloat32Array([LINE, 11, -2.5, 13, 0, 11, 2.5]),
				PackedFloat32Array([LINE, -9, 0, -13, 0]),
				PackedFloat32Array([LINE, -11, -2.5, -13, 0, -11, 2.5]),
				PackedFloat32Array([LINE, 0, 9, 0, 13]),
				PackedFloat32Array([LINE, -2.5, 11, 0, 13, 2.5, 11]),
				PackedFloat32Array([LINE, 0, -9, 0, -13]),
				PackedFloat32Array([LINE, -2.5, -11, 0, -13, 2.5, -11]),
			]
		"lingering":
			return [
				PackedFloat32Array([LINE, -12, 10, 12, 10]),
				PackedFloat32Array([LINE, -8, 8, -10, 3, -7, -2, -6, 3, -4, 8]),
				PackedFloat32Array([LINE, -2, 8, -4, 0, 0, -9, 3, 0, 1, 8]),
				PackedFloat32Array([LINE, 4, 8, 5, 2, 8, -2, 9, 3, 8, 8]),
			]
		"pulsing":
			return [
				PackedFloat32Array([LINE, -12, 0, -6, 0, -4, -4, -1, 8, 2, -10, 5, 4, 7, 0, 12, 0]),
			]
		"vortex":
			return [
				PackedFloat32Array(
					[
						LINE,
						1.5,
						0.0,
						1.8,
						0.7,
						1.6,
						1.6,
						1.1,
						2.5,
						0.0,
						3.2,
						-1.4,
						3.3,
						-2.8,
						2.8,
						-4.1,
						1.7,
						-4.8,
						0.0,
						-4.9,
						-2.0,
						-4.0,
						-4.0,
						-2.3,
						-5.6,
						-0.0,
						-6.5,
						2.6,
						-6.4,
						5.2,
						-5.2,
						7.2,
						-3.0,
						8.2,
						-0.0,
						7.9,
						3.3,
						6.4,
						6.4,
						3.6,
						8.7,
						0.0,
						9.8,
						-3.9,
						9.5,
						-7.5,
						7.5,
						-10.2,
						4.2,
						-11.5,
						0.0
					]
				),
				PackedFloat32Array([DOT, 0, 0, 2]),
			]
		"blood_magic":
			return [
				PackedFloat32Array(
					[AREA, 0, -12, 4, -5, 7, 1, 7, 6, 4, 10, 0, 11.5, -4, 10, -7, 6, -7, 1, -4, -5]
				),
			]
		"storm_step":
			return [
				PackedFloat32Array([LINE, -12, -6, -3, -6]),
				PackedFloat32Array([LINE, -13, 0, -1, 0]),
				PackedFloat32Array([LINE, -12, 6, -3, 6]),
				PackedFloat32Array([LINE, 3, -9, 12, 0, 3, 9]),
			]
		"cold_precision":
			return [
				PackedFloat32Array([RING, 0, 0, 8]),
				PackedFloat32Array([LINE, 0, -13, 0, -4]),
				PackedFloat32Array([LINE, 0, 4, 0, 13]),
				PackedFloat32Array([LINE, -13, 0, -4, 0]),
				PackedFloat32Array([LINE, 4, 0, 13, 0]),
				PackedFloat32Array([DOT, 0, 0, 2]),
			]
		"all_on_crit":
			return [
				PackedFloat32Array(
					[
						AREA,
						0.0,
						-12.5,
						1.9,
						-4.6,
						8.8,
						-8.8,
						4.6,
						-1.9,
						12.5,
						0.0,
						4.6,
						1.9,
						8.8,
						8.8,
						1.9,
						4.6,
						0.0,
						12.5,
						-1.9,
						4.6,
						-8.8,
						8.8,
						-4.6,
						1.9,
						-12.5,
						0.0,
						-4.6,
						-1.9,
						-8.8,
						-8.8,
						-1.9,
						-4.6
					]
				),
			]
		"life_spring":
			return [
				PackedFloat32Array([LINE, -9, 11, 9, 11]),
				PackedFloat32Array([LINE, 0, 11, 0, -3]),
				PackedFloat32Array([LINE, 0, -3, -4, -8, -8, -6]),
				PackedFloat32Array([LINE, 0, -3, 4, -8, 8, -6]),
				PackedFloat32Array([DOT, 0, -9, 2.2]),
				PackedFloat32Array([DOT, -9, -2, 1.8]),
				PackedFloat32Array([DOT, 9, -2, 1.8]),
			]
		"ember_beam":
			# Ein Strahl schräg nach oben rechts, zum Ende dicker, am Ende ein glühender Punkt.
			return [
				PackedFloat32Array([LINE, -12, 12, 0, 0]),
				PackedFloat32Array([AREA, -1, -3, 3, 1, 10, -6, 6, -10]),
				PackedFloat32Array([DOT, 9, -9, 3]),
			]
		"ember_spirits":
			# Zwei Glutkugeln mit Schweif, die einander umkreisen.
			return [
				PackedFloat32Array([LINE, -6, -4, -12, 2]),
				PackedFloat32Array([DOT, -5, -5, 4]),
				PackedFloat32Array([LINE, 6, 5, 12, -1]),
				PackedFloat32Array([DOT, 5, 5, 4]),
			]
		"rune_mine":
			# Ein Runenzeichen am Boden: Ring mit Kreuz und hellem Kern.
			return [
				PackedFloat32Array([RING, 0, 2, 9]),
				PackedFloat32Array([LINE, -9, 2, 9, 2]),
				PackedFloat32Array([LINE, 0, -7, 0, 11]),
				PackedFloat32Array([DOT, 0, 2, 3]),
			]
		"chain_fuse":
			# Zwei Minen, verbunden durch eine Lunte mit Funken in der Mitte.
			return [
				PackedFloat32Array([RING, -8, 5, 4]),
				PackedFloat32Array([RING, 8, -5, 4]),
				PackedFloat32Array([LINE, -4, 2, 4, -2]),
				PackedFloat32Array([DOT, 0, 0, 2.4]),
			]
		"pull":
			# Ein Geschoss, zu dessen Bahn zwei Bögen von den Seiten ziehen.
			return [
				PackedFloat32Array([LINE, -11, 0, 7, 0]),
				PackedFloat32Array([DOT, 9, 0, 3]),
				PackedFloat32Array([LINE, -6, -10, -1, -3]),
				PackedFloat32Array([LINE, -6, 10, -1, 3]),
			]
		"delayed_blast":
			# Ein steckendes Geschoss mit Zeiger: Ring, darin ein Uhrzeiger.
			return [
				PackedFloat32Array([RING, 0, 0, 8]),
				PackedFloat32Array([LINE, 0, 0, 0, -6]),
				PackedFloat32Array([LINE, 0, 0, 4, 2]),
				PackedFloat32Array([LINE, -12, 12, -6, 6]),
			]
		"reverb":
			# Ein Treffer, von dem zwei Wellen ausgehen.
			return [
				PackedFloat32Array([DOT, -6, 0, 3]),
				PackedFloat32Array([RING, -6, 0, 8]),
				PackedFloat32Array([RING, -6, 0, 13]),
			]
		"death_spark":
			# Ein Funkenstern: drei sich kreuzende Strahlen um einen hellen Kern.
			return [
				PackedFloat32Array([LINE, -9, -9, 9, 9]),
				PackedFloat32Array([LINE, -9, 9, 9, -9]),
				PackedFloat32Array([LINE, 0, -11, 0, 11]),
				PackedFloat32Array([DOT, 0, 0, 3.5]),
			]
		"overcharge":
			# Ein Blitz im Zickzack, der in einem Punkt endet.
			return [
				PackedFloat32Array([LINE, -4, -11, 3, -2]),
				PackedFloat32Array([LINE, 3, -2, -3, 2]),
				PackedFloat32Array([LINE, -3, 2, 5, 10]),
				PackedFloat32Array([DOT, 5, 10, 2.5]),
			]
		"pack":
			# Drei Glutpunkte nebeneinander, der mittlere größer.
			return [
				PackedFloat32Array([DOT, -8, 4, 2.6]),
				PackedFloat32Array([DOT, 0, -3, 3.6]),
				PackedFloat32Array([DOT, 8, 4, 2.6]),
				PackedFloat32Array([LINE, -10, 11, 10, 11]),
			]
		"burnout":
			# Ein Glutpunkt, der in einem Ring mit Strahlen zerplatzt.
			return [
				PackedFloat32Array([DOT, 0, 0, 3]),
				PackedFloat32Array([RING, 0, 0, 7]),
				PackedFloat32Array([LINE, 0, -9, 0, -12]),
				PackedFloat32Array([LINE, 9, 0, 12, 0]),
				PackedFloat32Array([LINE, 0, 9, 0, 12]),
				PackedFloat32Array([LINE, -9, 0, -12, 0]),
			]
		"focus_beam":
			# Zwei Linien laufen zu einem Brennpunkt zusammen, dahinter ein gebündelter Strahl.
			return [
				PackedFloat32Array([LINE, -12, -8, 0, 0]),
				PackedFloat32Array([LINE, -12, 8, 0, 0]),
				PackedFloat32Array([LINE, 0, 0, 12, 0]),
				PackedFloat32Array([DOT, 0, 0, 2.4]),
			]
		"split_beam":
			# Ein Strahl, der sich an einem Punkt in drei Strahlen auffächert.
			return [
				PackedFloat32Array([LINE, -12, 0, -1, 0]),
				PackedFloat32Array([LINE, -1, 0, 11, -9]),
				PackedFloat32Array([LINE, -1, 0, 12, 0]),
				PackedFloat32Array([LINE, -1, 0, 11, 9]),
				PackedFloat32Array([DOT, -1, 0, 2]),
			]
		"seeking":
			return [
				PackedFloat32Array([RING, 6, -6, 5.5]),
				PackedFloat32Array([DOT, 6, -6, 1.8]),
				PackedFloat32Array([LINE, -12, 11, -9, 4, -4, 0, 1, -2]),
				PackedFloat32Array([LINE, -3, -5, 1, -2, -1, 2]),
			]
	return []


## Zeichnet die Glyphe mit dunklem Rand unter der Tinte, damit sie auf jedem Stein lesbar ist.
static func paint(painter: ItemArtPainter, glyph_id: String, ink: Color, size: float) -> void:
	var strokes := get_strokes(glyph_id)
	for pass_index in 2:
		var color := EDGE if pass_index == 0 else ink
		var grow := 2.4 if pass_index == 0 else 0.0
		for stroke in strokes:
			_paint_stroke(painter, stroke, color, size, grow)


static func _paint_stroke(
	painter: ItemArtPainter, stroke: PackedFloat32Array, color: Color, size: float, grow: float
) -> void:
	var kind := stroke[0]
	if is_equal_approx(kind, LINE):
		painter.polyline(_points(stroke, size), color, 2.8 * size + grow)
	elif is_equal_approx(kind, AREA):
		var area := _points(stroke, size)
		if grow > 0.0:
			area.append(area[0])
			painter.polyline(area, color, grow)
		else:
			painter.fill(area, color)
	elif is_equal_approx(kind, RING):
		var center := Vector2(stroke[1], stroke[2]) * size
		var ring := ItemArtShapes.arc(center, stroke[3] * size, stroke[3] * size, 0.0, TAU, 24)
		painter.polyline(ring, color, 2.6 * size + grow)
	else:
		painter.dot(Vector2(stroke[1], stroke[2]) * size, stroke[3] * size + grow * 0.5, color)


static func _points(stroke: PackedFloat32Array, size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(1, stroke.size() - 1, 2):
		points.append(Vector2(stroke[index], stroke[index + 1]) * size)
	return points
