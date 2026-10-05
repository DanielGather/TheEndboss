class_name WarlockWaveConfig
extends Resource
## Die Welle des Warlock, seine zweite Fähigkeit ab Phase 2 (`phase2.waterWave` in
## warlock.gameplay.config.ts in TheIdle; der Name stammt aus einem früheren Entwurf). Eine gerade
## Linie, die vom Boss in Richtung der Figur wandert und dabei länger wird. Ort und Länge (Größe)
## sind unabhängig voneinander einstellbar (Regel 8: unabhängige Werte bleiben getrennt).

@export_group("Schaden")
## Schaden an der Figur bei einem Treffer (höchstens einer je Welle). Referenzwert (damage): 20.
@export var damage: float = 20.0

@export_group("Takt")
## Abstand zwischen zwei Wellen in Sekunden, fest; die erste Welle kommt sofort beim Eintritt in
## Phase 2. Referenzwert (intervalSeconds): 3.
@export var interval_s: float = 3.0

@export_group("Reise")
## Wie weit der Ort der Welle beim Auslösen schon vom Boss entfernt ist (Einheiten); 0 = direkt am
## Boss. Referenzwert (startRadius): 0.
@export var start_radius: float = 0.0
## Wie weit die Welle reisen darf, in Prozent der Entfernung vom Boss zur weitesten Ecke der Arena.
## 100 = sie erreicht jeden Punkt der Arena, egal wo der Boss beim Auslösen stand; weniger = sie
## bleibt davor stehen. Referenzwert (reachPercent): 100.
@export var reach_percent: float = 100.0
## Mit welcher Geschwindigkeit der Ort der Welle wandert (Einheiten pro Sekunde); Reichweite durch
## Geschwindigkeit ist, wie lange sie aktiv bleibt. Referenzwert (speed): 225.
@export var speed: float = 225.0

@export_group("Größe")
## Länge der Linie beim Auslösen (Einheiten). Referenzwert (startLengthPx): 60.
@export var start_length_px: float = 60.0
## Größte Länge der Linie (Einheiten). Referenzwert (endLengthPx): 600.
@export var end_length_px: float = 600.0
## In dieser Zeit (Sekunden) erreicht die Linie ihre Endlänge, danach bleibt sie dabei. 0 = sofort.
## Eine eigene Uhr, unabhängig von Reisegeschwindigkeit und Reichweite. Referenzwert
## (growthDurationSeconds): 2.5.
@export var growth_duration_s: float = 2.5
## Verlauf des Wachstums: gleichmäßig oder schnell am Anfang. Referenzwert (growthCurve): linear.
@export var growth_curve: WarlockHitbox.GrowthCurve = WarlockHitbox.GrowthCurve.LINEAR
## Dicke der Linie (Einheiten), unabhängig von der Länge. Referenzwert (thicknessPx): 9.
@export var thickness_px: float = 9.0

@export_group("Hitbox")
## Die Hitbox ist so viel größer (positiv) oder kleiner (negativ) als die Grafik, an jeder Seite
## (Einheiten). Referenzwert (hitboxPaddingPx): 0.
@export var hitbox_padding_px: float = 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_timing_problems())
	problems.append_array(_find_size_problems())
	return problems


func _find_timing_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(damage) or damage < 0.0:
		problems.append("damage muss endlich und mindestens 0 sein (ist %s)." % damage)
	if not is_finite(interval_s) or interval_s <= 0.0:
		problems.append("interval_s muss endlich und größer als 0 sein (ist %s)." % interval_s)
	if not is_finite(start_radius) or start_radius < 0.0:
		problems.append("start_radius muss endlich und mindestens 0 sein (ist %s)." % start_radius)
	if not is_finite(reach_percent) or reach_percent <= 0.0:
		problems.append(
			"reach_percent muss endlich und größer als 0 sein (ist %s)." % reach_percent
		)
	if not is_finite(speed) or speed <= 0.0:
		problems.append("speed muss endlich und größer als 0 sein (ist %s)." % speed)
	return problems


func _find_size_problems() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(start_length_px) or start_length_px <= 0.0:
		problems.append(
			"start_length_px muss endlich und größer als 0 sein (ist %s)." % start_length_px
		)
	if not is_finite(end_length_px) or end_length_px <= 0.0:
		problems.append(
			"end_length_px muss endlich und größer als 0 sein (ist %s)." % end_length_px
		)
	if not is_finite(growth_duration_s) or growth_duration_s < 0.0:
		problems.append(
			"growth_duration_s muss endlich und mindestens 0 sein (ist %s)." % growth_duration_s
		)
	if not is_finite(thickness_px) or thickness_px <= 0.0:
		problems.append("thickness_px muss endlich und größer als 0 sein (ist %s)." % thickness_px)
	if not is_finite(hitbox_padding_px):
		problems.append("hitbox_padding_px muss endlich sein (ist %s)." % hitbox_padding_px)
		return problems
	# Die Hitbox ist ein Rechteck: Die Hälften dürfen mit dem Padding nicht unter 0 fallen.
	if thickness_px / 2.0 + hitbox_padding_px < 0.0:
		problems.append(
			(
				"hitbox_padding_px macht die Hitbox dünner als 0 (Dicke %s, Padding %s)."
				% [thickness_px, hitbox_padding_px]
			)
		)
	var shortest_length_px := minf(start_length_px, end_length_px)
	if shortest_length_px / 2.0 + hitbox_padding_px < 0.0:
		problems.append(
			(
				"hitbox_padding_px macht die Hitbox kürzer als 0 (kürzeste Länge %s, Padding %s)."
				% [shortest_length_px, hitbox_padding_px]
			)
		)
	return problems
