class_name AnchorLook
extends Resource
## Die Optik eines Seelenankers und seines Bands zum Boss (PRD Boss3_Seelenhirte, Abschnitt 9.4):
## stehender Kristall mit Verlauf und Umriss, der sanft schwebt, ein Sockel in der Größe der
## Hitbox, eine eigene Leiste, Aufblitzen bei Treffern, Warnung vor der Fokus-Heilung, grüner Ring
## bei der Heilung, Splitter beim Zerspringen und Erscheinen aus dem Boden. Nur Optik.

@export_group("Kristall")
## Breite und Höhe des Kristalls (schmale Raute) in Einheiten.
@export var crystal_size: Vector2 = Vector2(44.0, 84.0)
## Farbe unten (dunkles Petrol).
@export var color_bottom: Color = Color("0f6e7a")
## Farbe oben (Türkis).
@export var color_top: Color = Color("3fe0c5")
## Farbe des hellen Umrisses.
@export var outline_color: Color = Color("d6fff5")
## Breite des Umrisses.
@export var outline_width: float = 2.0
## Pulse des Umrisses pro Sekunde im Normalfall.
@export var outline_pulse_hz: float = 1.5
## Pulse des Umrisses pro Sekunde kurz vor der Fokus-Heilung.
@export var warning_outline_pulse_hz: float = 6.0
## Geringste Deckkraft des pulsierenden Umrisses (0 bis 1; die größte ist 1).
@export var outline_pulse_min_alpha: float = 0.2
## Wie hoch der Kristall auf und ab schwebt, in Einheiten.
@export var hover_px: float = 4.0
## Wie lange ein Auf und Ab dauert, in Sekunden.
@export var hover_s: float = 1.2
## Farbe des Sockels am Boden (additiv, Radius = Hitbox).
@export var socket_color: Color = Color("3fe0c5")
## Deckkraft des Sockels (0 bis 1).
@export var socket_alpha: float = 0.35
## Die kleine Lebensleiste über dem Anker.
@export var health_bar: HealthBarConfig

@export_group("Rückmeldung")
## Wie lange der Kristall bei einem Treffer weiß aufblitzt, in Millisekunden.
@export var hit_flash_ms: float = 80.0
## Helligkeit des Aufblitzens (`modulate`, 1 = normal, größer = heller bis weiß).
@export var hit_flash_brightness: float = 3.0
## So viele Sekunden vor der Fokus-Heilung blinkt die Leiste und der Umriss pulsiert schneller.
@export var warning_s: float = 1.0
## Wie oft die Leiste in der Warnung pro Sekunde blinkt.
@export var warning_blink_hz: float = 6.0
## Farbe des Rings, der bei der Fokus-Heilung von unten nach oben läuft.
@export var regen_ring_color: Color = Color("6dff8a")
## Dauer dieses Rings in Millisekunden.
@export var regen_ring_ms: float = 300.0
## Breite dieses Rings.
@export var regen_ring_width: float = 3.0
## Höhe des Rings im Verhältnis zu seiner Breite (eine flache Ellipse um den Kristall).
@export var regen_ring_flatness: float = 0.33
## Punkte, aus denen der Ring gebaut wird.
@export var regen_ring_points: int = 16
## Wie lange der Kristall aus dem Boden wächst, in Millisekunden.
@export var appear_ms: float = 300.0

@export_group("Zerspringen")
## Splitter beim Zerspringen.
@export var shard_amount: int = 16
## Dauer der Splitter in Sekunden.
@export var shard_s: float = 0.5
## Tempo der Splitter in Einheiten pro Sekunde.
@export var shard_speed: float = 160.0
## Größe eines Splitters in Einheiten.
@export var shard_size: float = 5.0
## Kamerawackeln beim Zerspringen: Stärke in Pixeln.
@export var destroy_shake_px: float = 2.0
## Kamerawackeln beim Zerspringen: Dauer in Millisekunden.
@export var destroy_shake_ms: float = 150.0

@export_group("Band zum Boss")
## Farbe des schmalen, hellen Kerns.
@export var band_core_color: Color = Color("d6fff5")
## Breite des Kerns.
@export var band_core_width: float = 3.0
## Farbe des breiten Glühens unter dem Kern.
@export var band_glow_color: Color = Color("3fe0c5")
## Breite des Glühens.
@export var band_glow_width: float = 12.0
## Deckkraft des Glühens (0 bis 1).
@export var band_glow_alpha: float = 0.35
## Länge eines hellen Abschnitts im Band (Einheiten).
@export var band_stripe_length: float = 16.0
## Länge der Lücke zwischen zwei hellen Abschnitten (Einheiten).
@export var band_stripe_gap: float = 16.0
## Tempo, mit dem die Energie vom Anker zum Boss fließt (Einheiten pro Sekunde).
@export var band_scroll_speed: float = 80.0
## Wie lange das Band nach dem Zerspringen verblasst, in Millisekunden.
@export var band_fade_ms: float = 200.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if health_bar == null:
		problems.append("health_bar fehlt.")
	else:
		for problem in health_bar.validate():
			problems.append("health_bar: %s" % problem)
	if not crystal_size.is_finite() or crystal_size.x <= 0.0 or crystal_size.y <= 0.0:
		problems.append("crystal_size muss in beiden Richtungen größer als 0 sein.")
	var ratios: Dictionary[String, float] = {
		"socket_alpha": socket_alpha,
		"band_glow_alpha": band_glow_alpha,
		"outline_pulse_min_alpha": outline_pulse_min_alpha,
		"regen_ring_flatness": regen_ring_flatness,
	}
	for value_name in ratios:
		var value := ratios[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	var positive_values: Dictionary[String, float] = {
		"outline_width": outline_width,
		"hover_s": hover_s,
		"hit_flash_ms": hit_flash_ms,
		"regen_ring_ms": regen_ring_ms,
		"regen_ring_width": regen_ring_width,
		"appear_ms": appear_ms,
		"shard_s": shard_s,
		"shard_size": shard_size,
		"band_core_width": band_core_width,
		"band_glow_width": band_glow_width,
		"band_stripe_length": band_stripe_length,
		"band_fade_ms": band_fade_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"outline_pulse_hz": outline_pulse_hz,
		"warning_outline_pulse_hz": warning_outline_pulse_hz,
		"hover_px": hover_px,
		"warning_s": warning_s,
		"warning_blink_hz": warning_blink_hz,
		"shard_speed": shard_speed,
		"destroy_shake_px": destroy_shake_px,
		"destroy_shake_ms": destroy_shake_ms,
		"band_stripe_gap": band_stripe_gap,
		"band_scroll_speed": band_scroll_speed,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if shard_amount < 0:
		problems.append("shard_amount muss mindestens 0 sein (ist %d)." % shard_amount)
	if not is_finite(hit_flash_brightness) or hit_flash_brightness < 1.0:
		problems.append(
			"hit_flash_brightness muss mindestens 1 sein (ist %s)." % hit_flash_brightness
		)
	if regen_ring_points < 8:
		problems.append("regen_ring_points muss mindestens 8 sein (ist %d)." % regen_ring_points)
	return problems
