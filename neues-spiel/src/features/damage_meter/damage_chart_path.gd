class_name DamageChartPath
extends RefCounted
## Die reine Rechnung hinter dem DPS-Verlauf (PRD Damage-Meter A6): Strichart entlang einer ganzen
## Linie, Namen am Linienende ohne Überlappung, runde Obergrenze der Werte-Achse, Zeitschritt der
## Zeit-Achse. Ohne Node, deshalb ohne Fenster testbar.

## Runde Obergrenzen je Zehnerpotenz: geteilt durch vier Marken ergeben sie glatte Werte
## (2.000 → 500er-Schritte, 6.000 → 1.500er-Schritte).
const NICE_STEPS: Array[float] = [1.0, 2.0, 4.0, 6.0, 8.0, 10.0]


## Teilt eine Linie in Striche von `dash` und Lücken von `gap` (px). Die Phase läuft über die Knicke
## weiter: Bei vielen kurzen Stücken sähe die Linie sonst durchgezogen aus. `dash` 0 = durchgezogen.
static func dash_segments(
	points: PackedVector2Array, dash: float, gap: float
) -> Array[PackedVector2Array]:
	var segments: Array[PackedVector2Array] = []
	if points.size() < 2:
		return segments
	if dash <= 0.0 or gap <= 0.0:
		segments.append(points)
		return segments
	var is_drawing := true
	var remaining := dash
	var current := PackedVector2Array([points[0]])
	for index in range(1, points.size()):
		var from := points[index - 1]
		var to := points[index]
		var length := from.distance_to(to)
		var walked := 0.0
		while length - walked > remaining:
			walked += remaining
			var cut := from.lerp(to, walked / length)
			if is_drawing:
				if current[current.size() - 1] != cut:
					current.append(cut)
				segments.append(current)
			else:
				current = PackedVector2Array([cut])
			is_drawing = not is_drawing
			remaining = dash if is_drawing else gap
		remaining -= length - walked
		if is_drawing and current[current.size() - 1] != to:
			current.append(to)
	if is_drawing and current.size() >= 2:
		segments.append(current)
	return segments


## Zeichnet Striche Stück für Stück auf `canvas`. `draw_polyline` mit Kantenglättung zerfällt an
## spitzen Knicken in Punkte (steile Spitzen sahen gestrichelt aus, Screenshot); einzelne Stücke
## bleiben ganz.
static func draw_segments(
	canvas: CanvasItem, segments: Array[PackedVector2Array], color: Color, width: float
) -> void:
	for segment in segments:
		for index in range(1, segment.size()):
			canvas.draw_line(segment[index - 1], segment[index], color, width, true)


## Schiebt die Höhen der Namen am Linienende auseinander, bis je zwei mindestens `min_gap` (px)
## auseinanderliegen, und hält sie zwischen `top` und `bottom`. Die Reihenfolge der Eingabe bleibt.
static func spread_labels(
	ys: PackedFloat32Array, min_gap: float, top: float, bottom: float
) -> PackedFloat32Array:
	var order: Array[int] = []
	for index in ys.size():
		order.append(index)
	order.sort_custom(
		func(a: int, b: int) -> bool: return ys[a] < ys[b] or (ys[a] == ys[b] and a < b)
	)
	var spread := ys.duplicate()
	for rank in order.size():
		var floor_y := top if rank == 0 else spread[order[rank - 1]] + min_gap
		spread[order[rank]] = maxf(spread[order[rank]], floor_y)
	for rank in range(order.size() - 1, -1, -1):
		var ceiling_y := bottom if rank == order.size() - 1 else spread[order[rank + 1]] - min_gap
		spread[order[rank]] = minf(spread[order[rank]], ceiling_y)
	return spread


## Die nächste runde Zahl ab `value` (`NICE_STEPS` je Zehnerpotenz); ohne Wert 1.
static func nice_ceiling(value: float) -> float:
	if value <= 0.0:
		return 1.0
	var power := pow(10.0, floorf(log(value) / log(10.0)))
	for step in NICE_STEPS:
		if step * power >= value * (1.0 - 1e-9):
			return step * power
	return 10.0 * power


## Der kleinste Schritt aus `steps` (Sekunden), mit dem die Zeit-Achse über `run_s` höchstens
## `max_ticks` Marken bekommt (0 eingeschlossen); reicht keiner, ganze Minuten.
static func pick_time_step(run_s: float, steps: PackedFloat32Array, max_ticks: int) -> float:
	var intervals := maxi(max_ticks - 1, 1)
	for step in steps:
		if step > 0.0 and floori(run_s / step) <= intervals:
			return step
	return ceilf(run_s / intervals / 60.0) * 60.0
