class_name FxSparks
extends RefCounted
## Kleine Funken für die Optik der Zauber (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5):
## Glut am Trefferpunkt des Glutstrahls, aufstiebende und zusammenfliegende Funken der Glutgeister,
## Glut der Runenmine. Jeder Funke fliegt gerade, wird langsamer, steigt mit dem Auftrieb und
## verblasst; gezeichnet als kurzer Strich in Flugrichtung. Feste Obergrenze: Ein Funke über ihr
## fällt weg (Leistung). Nur Darstellung.

## Auftrieb in Einheiten je Sekunde zum Quadrat (nach oben; 0 = keiner).
var rise_px_per_s2: float = 0.0
## Anteil des Tempos, den ein Funke je Sekunde verliert (0 bis 1).
var drag_per_s: float = 0.0

var _max_count: int = 0
var _positions: PackedVector2Array = PackedVector2Array()
var _velocities: PackedVector2Array = PackedVector2Array()
var _ages_ms: PackedFloat32Array = PackedFloat32Array()
var _lives_ms: PackedFloat32Array = PackedFloat32Array()
var _colors: PackedColorArray = PackedColorArray()
var _widths: PackedFloat32Array = PackedFloat32Array()


static func create(max_count: int) -> FxSparks:
	var sparks := FxSparks.new()
	sparks._max_count = maxi(0, max_count)
	return sparks


## Ein Funke bei `at` mit diesem Tempo (Einheiten je Sekunde), dieser Lebensdauer, Farbe und Breite.
## Über der Obergrenze nichts.
func emit(at: Vector2, velocity: Vector2, life_ms: float, color: Color, width: float) -> void:
	if _positions.size() >= _max_count or life_ms <= 0.0:
		return
	_positions.append(at)
	_velocities.append(velocity)
	_ages_ms.append(0.0)
	_lives_ms.append(life_ms)
	_colors.append(color)
	_widths.append(width)


## Lässt alle Funken um `delta_ms` altern; abgelaufene fallen weg.
func advance(delta_ms: float) -> void:
	if _positions.is_empty():
		return
	var delta_s := delta_ms / 1000.0
	var keep_share := maxf(0.0, 1.0 - drag_per_s * delta_s)
	var index := _positions.size() - 1
	while index >= 0:
		_ages_ms[index] += delta_ms
		if _ages_ms[index] >= _lives_ms[index]:
			_remove(index)
		else:
			_velocities[index] = (
				_velocities[index] * keep_share + Vector2(0.0, -rise_px_per_s2 * delta_s)
			)
			_positions[index] += _velocities[index] * delta_s
		index -= 1


## Zeichnet alle Funken als Striche (`streak_s` Sekunden Flug lang) auf `canvas`.
func draw(canvas: CanvasItem, streak_s: float = 0.025) -> void:
	for index in _positions.size():
		var fade := 1.0 - _ages_ms[index] / _lives_ms[index]
		var color := _colors[index]
		color.a *= fade
		var tail := _positions[index] - _velocities[index] * streak_s
		canvas.draw_line(tail, _positions[index], color, maxf(1.0, _widths[index] * fade), true)


func get_count() -> int:
	return _positions.size()


func clear() -> void:
	_positions.clear()
	_velocities.clear()
	_ages_ms.clear()
	_lives_ms.clear()
	_colors.clear()
	_widths.clear()


func _remove(index: int) -> void:
	_positions.remove_at(index)
	_velocities.remove_at(index)
	_ages_ms.remove_at(index)
	_lives_ms.remove_at(index)
	_colors.remove_at(index)
	_widths.remove_at(index)
