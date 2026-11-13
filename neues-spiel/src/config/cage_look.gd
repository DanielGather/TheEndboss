class_name CageLook
extends Resource
## Die Optik des Knochengefängnisses (PRD Boss3_Seelenhirte, Abschnitt 9.6): die Ansage (ein Ring
## aus Zacken schließt sich über der Figur), der Käfig aus Knochenzacken mit Verbindungsring und
## eigener Leiste, das Aufblitzen der getroffenen Seite, der Zünder-Ring mit Füllfläche, der
## Einschlag (Lichtsäule, Ring, Funken, Kamerawackeln) und das Ende des Käfigs (zerstört: Zacken
## fliegen nach außen; verlassen: er fällt in sich zusammen). Radius, Sprengradius und Zeiten der
## Mechanik stehen in der `BoneCageConfig`. Nur Optik.

@export_group("Ansage")
## Zacken des Rings, der sich über der Figur schließt.
@export var announce_spike_count: int = 12
## Radius, bei dem der Ring beginnt (er schließt sich bis zum Radius des Käfigs).
@export var announce_start_radius: float = 140.0
## Breite (am Fuß) und Länge eines Zackens der Ansage.
@export var announce_spike_size: Vector2 = Vector2(10.0, 18.0)
## Farbe der Ansage (Vorwarnung: Rot-Violett).
@export var announce_color: Color = Color("ff3b6b")

@export_group("Käfig")
## Knochenzacken im Kreis.
@export var spike_count: int = 12
## Breite (am Fuß) und Höhe eines Knochenzackens.
@export var spike_size: Vector2 = Vector2(16.0, 34.0)
## Farbe der Zacken (Knochenweiß).
@export var bone_color: Color = Color("ece6d2")
## Farbe des dunklen Umrisses der Zacken.
@export var bone_outline_color: Color = Color("8f8a78")
## Breite dieses Umrisses.
@export var bone_outline_width: float = 2.0
## Wie lange die Zacken aus dem Boden wachsen, in Millisekunden.
@export var grow_ms: float = 150.0
## Farbe des dünnen Verbindungsrings.
@export var ring_color: Color = Color("ece6d2", 0.6)
## Breite des Verbindungsrings.
@export var ring_width: float = 2.0
## Punkte, aus denen Kreise und Ringe gebaut werden.
@export var circle_points: int = 48
## Die kleine Lebensleiste über dem Käfig.
@export var health_bar: HealthBarConfig

@export_group("Treffer von innen")
## Wie lange die getroffene Seite weiß aufblitzt, in Millisekunden.
@export var hit_flash_ms: float = 80.0
## Helligkeit des Aufblitzens (`modulate`, 1 = normal, größer = heller bis weiß).
@export var hit_flash_brightness: float = 3.0
## Zacken innerhalb dieses Winkels um die Einschlagstelle blitzen auf, in Grad.
@export var hit_flash_span_deg: float = 70.0
## Knochensplitter bei einem Treffer.
@export var splinter_amount: int = 8
## Tempo der Splitter in Einheiten pro Sekunde.
@export var splinter_speed: float = 140.0
## Dauer der Splitter in Sekunden.
@export var splinter_s: float = 0.35
## Größe eines Splitters.
@export var splinter_size: float = 6.0

@export_group("Zünder")
## Farbe des Rings, der vom Sprengradius auf 0 schrumpft.
@export var fuse_ring_color: Color = Color("ff3b6b")
## Breite dieses Rings.
@export var fuse_ring_width: float = 3.0
## Farbe der Füllfläche unter dem Ring.
@export var fuse_fill_color: Color = Color("5a0f2e")
## Deckkraft der Füllfläche kurz vor dem Einschlag (sie wächst von 0 bis hierhin; 0 bis 1).
@export var fuse_fill_max_alpha: float = 0.55
## In den letzten Sekunden blinkt der Ring schnell.
@export var fuse_blink_last_s: float = 1.0
## So oft blinkt er dann pro Sekunde.
@export var fuse_blink_hz: float = 8.0

@export_group("Einschlag")
## Farbe der Lichtsäule von oben (additiv).
@export var pillar_color: Color = Color("ffb3c8")
## Breite der Lichtsäule.
@export var pillar_width: float = 70.0
## Höhe der Lichtsäule (sie reicht von oben bis zur Mitte des Einschlags).
@export var pillar_height: float = 520.0
## Wie lange die Lichtsäule steht, in Millisekunden.
@export var pillar_ms: float = 200.0
## Farbe des Rings, der sich auf den Sprengradius ausdehnt.
@export var blast_ring_color: Color = Color("ff3b6b")
## Breite dieses Rings.
@export var blast_ring_width: float = 5.0
## Wie lange er sich ausdehnt und verblasst, in Millisekunden.
@export var blast_ring_ms: float = 260.0
## Funken beim Einschlag.
@export var blast_spark_amount: int = 24
## Tempo der Funken in Einheiten pro Sekunde.
@export var blast_spark_speed: float = 260.0
## Dauer der Funken in Sekunden.
@export var blast_spark_s: float = 0.5
## Größe eines Funkens.
@export var blast_spark_size: float = 10.0
## Kamerawackeln beim Einschlag: Stärke in Pixeln.
@export var blast_shake_px: float = 5.0
## Kamerawackeln beim Einschlag: Dauer in Millisekunden.
@export var blast_shake_ms: float = 220.0

@export_group("Ende des Käfigs")
## Zerstört: Splitter, die nach außen fliegen.
@export var break_amount: int = 24
## Tempo dieser Splitter in Einheiten pro Sekunde.
@export var break_speed: float = 220.0
## Dauer dieser Splitter in Sekunden.
@export var break_s: float = 0.5
## Herausgeblinkt: So lange fällt der Käfig in sich zusammen, in Millisekunden.
@export var collapse_ms: float = 200.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	var sizes: Dictionary[String, Vector2] = {
		"announce_spike_size": announce_spike_size,
		"spike_size": spike_size,
	}
	for value_name in sizes:
		var size := sizes[value_name]
		if not size.is_finite() or size.x <= 0.0 or size.y <= 0.0:
			problems.append("%s muss in beiden Richtungen größer als 0 sein." % value_name)
	var counts: Dictionary[String, int] = {
		"announce_spike_count": announce_spike_count,
		"spike_count": spike_count,
		"circle_points": circle_points,
	}
	for value_name in counts:
		if counts[value_name] < 3:
			problems.append(
				"%s muss mindestens 3 sein (ist %d)." % [value_name, counts[value_name]]
			)
	var amounts: Dictionary[String, int] = {
		"splinter_amount": splinter_amount,
		"blast_spark_amount": blast_spark_amount,
		"break_amount": break_amount,
	}
	for value_name in amounts:
		if amounts[value_name] < 0:
			problems.append(
				"%s muss mindestens 0 sein (ist %d)." % [value_name, amounts[value_name]]
			)
	problems.append_array(_find_number_problems())
	return problems


func _find_number_problems() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"announce_start_radius": announce_start_radius,
		"bone_outline_width": bone_outline_width,
		"grow_ms": grow_ms,
		"ring_width": ring_width,
		"hit_flash_ms": hit_flash_ms,
		"hit_flash_span_deg": hit_flash_span_deg,
		"splinter_s": splinter_s,
		"splinter_size": splinter_size,
		"fuse_ring_width": fuse_ring_width,
		"pillar_width": pillar_width,
		"pillar_height": pillar_height,
		"pillar_ms": pillar_ms,
		"blast_ring_width": blast_ring_width,
		"blast_ring_ms": blast_ring_ms,
		"blast_spark_s": blast_spark_s,
		"blast_spark_size": blast_spark_size,
		"break_s": break_s,
		"collapse_ms": collapse_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"splinter_speed": splinter_speed,
		"fuse_blink_last_s": fuse_blink_last_s,
		"fuse_blink_hz": fuse_blink_hz,
		"blast_spark_speed": blast_spark_speed,
		"blast_shake_px": blast_shake_px,
		"blast_shake_ms": blast_shake_ms,
		"break_speed": break_speed,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if not is_finite(fuse_fill_max_alpha) or fuse_fill_max_alpha < 0.0 or fuse_fill_max_alpha > 1.0:
		problems.append(
			"fuse_fill_max_alpha muss zwischen 0 und 1 liegen (ist %s)." % fuse_fill_max_alpha
		)
	if not is_finite(hit_flash_brightness) or hit_flash_brightness < 1.0:
		problems.append(
			"hit_flash_brightness muss mindestens 1 sein (ist %s)." % hit_flash_brightness
		)
	return problems
