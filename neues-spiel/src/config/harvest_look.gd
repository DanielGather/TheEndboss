class_name HarvestLook
extends Resource
## Die Optik der Seelenernte am Boss und in der Arena (PRD Boss3_Seelenhirte, Abschnitt 9.5):
## Bodenkreis beim Teleport, Immun-Schimmer und Schutzring, Text und Funken bei abgewehrten
## Treffern, Zauberleiste (ab `cast_danger_from` rot und pulsierend), Arena-Färbung, die letzten
## Sekunden, Blitz beim fertigen und Zerspringen beim abgebrochenen Zauber, der erschöpfte Boss.

@export_group("Teleport")
## Farbe des Bodenkreises in der Mitte.
@export var marker_color: Color = Color("3fe0c5")
## Radius des Bodenkreises.
@export var marker_radius: float = 90.0
## Deckkraft des Bodenkreises (0 bis 1).
@export var marker_alpha: float = 0.5

@export_group("Immun")
## Text an der Einschlagstelle, wenn ein Feuerball abprallt.
@export var immune_text: String = "Immun"
## Farbe von Schimmer, Schutzring und Abprall-Funken (Weiß-Blau).
@export var immune_color: Color = Color("cfe8ff")
## Radius des drehenden Schutzrings um den Boss.
@export var immune_ring_radius: float = 80.0
## Breite des Schutzrings.
@export var immune_ring_width: float = 3.0
## Umdrehungen des Schutzrings pro Sekunde.
@export var immune_ring_spin_hz: float = 0.25
## Anteil des Kreises, den der Schutzring zeigt (ein offener Bogen zeigt die Drehung).
@export var immune_ring_arc_ratio: float = 0.8
## Nutzt der Schimmer den Shader `immune_shimmer.gdshader`? Aus: nur der Ring.
@export var use_shader: bool = true
## Tempo, mit dem der helle Umriss über den Körper wandert (Durchläufe pro Sekunde).
@export var shimmer_speed: float = 1.5
## Breite des wandernden hellen Bands (Anteil der Bildhöhe, 0 bis 1).
@export var shimmer_width: float = 0.2
## Funken beim Abprallen.
@export var deflect_spark_amount: int = 8
## Tempo der Abprall-Funken in Einheiten pro Sekunde.
@export var deflect_spark_speed: float = 120.0
## Dauer des Funkenstoßes in Sekunden.
@export var deflect_spark_s: float = 0.25
## Größe der Funken (Abprall, Zerspringen, Erschöpft) in Einheiten.
@export var spark_size: float = 4.0
## Punkte, aus denen Kreise und Ringe gebaut werden.
@export var circle_points: int = 48

@export_group("Zauberleiste")
## Die Leiste des Zaubers über dem Boss (türkis).
@export var cast_bar: HealthBarConfig
## Dieselbe Leiste, sobald es gefährlich wird (rot).
@export var cast_bar_danger: HealthBarConfig
## Ab diesem Fortschritt (0 bis 1) ist die Leiste rot und pulsiert.
@export var cast_danger_from: float = 0.75
## Wie oft die rote Leiste pro Sekunde pulsiert.
@export var danger_pulse_hz: float = 4.0
## Geringste Deckkraft der pulsierenden roten Leiste (0 bis 1; die größte ist 1).
@export var danger_pulse_min_alpha: float = 0.5

@export_group("Arena")
## Farbe der Arena beim fertigen Zauber; das Alpha ist die größte Deckkraft.
@export var tint_color: Color = Color(Color("5a0f2e"), 0.45)
## In den letzten so vielen Sekunden wackelt die Kamera und die Leiste blinkt.
@export var last_seconds: float = 3.0
## Stärke des Kamerawackelns in den letzten Sekunden (Pixel).
@export var last_seconds_shake_px: float = 2.0
## Dauer eines Wackel-Anstoßes in Millisekunden (wird jeden Frame erneuert).
@export var last_seconds_shake_ms: float = 100.0
## Wie oft die Leiste in den letzten Sekunden pro Sekunde blinkt.
@export var last_seconds_blink_hz: float = 6.0
## Farbe des Blitzes über der ganzen Arena, wenn der Zauber fertig ist.
@export var complete_flash_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Dauer dieses Blitzes in Millisekunden.
@export var complete_flash_ms: float = 150.0
## Bricht der Zauber ab, verblasst die Arena-Färbung in so vielen Millisekunden.
@export var interrupt_fade_ms: float = 400.0
## Splitter, wenn die Leiste beim Abbruch zerspringt.
@export var shatter_amount: int = 20
## Dauer des Zerspringens in Sekunden.
@export var shatter_s: float = 0.4
## Tempo der Splitter in Einheiten pro Sekunde.
@export var shatter_speed: float = 160.0

@export_group("Erschöpft")
## Helligkeit des erschöpften Bosses (`modulate`, 1 = normal).
@export var exhausted_brightness: float = 0.55
## Bilder pro Sekunde des langsamen `idle` im Erschöpft-Zustand.
@export var exhausted_fps: float = 3.0
## Text über der Leiste des erschöpften Bosses.
@export var exhausted_text: String = "Erschöpft"
## Lage des Texts relativ zur Körpermitte.
@export var exhausted_text_offset: Vector2 = Vector2(0.0, -130.0)
## Schriftgröße des Texts in Pixeln.
@export var exhausted_font_size_px: int = 16
## Farbe des Texts.
@export var exhausted_text_color: Color = Color("cfe8ff")
## Kleine fallende Funken am erschöpften Boss.
@export var exhausted_spark_amount: int = 10
## Lebensdauer eines fallenden Funkens in Sekunden.
@export var exhausted_spark_s: float = 1.0
## Tempo der fallenden Funken in Einheiten pro Sekunde.
@export var exhausted_spark_speed: float = 30.0
## Farbe der fallenden Funken.
@export var exhausted_spark_color: Color = Color("d6fff5")


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var bars: Dictionary[String, HealthBarConfig] = {
		"cast_bar": cast_bar, "cast_bar_danger": cast_bar_danger
	}
	for bar_name in bars:
		if bars[bar_name] == null:
			problems.append("%s fehlt." % bar_name)
			continue
		for problem in bars[bar_name].validate():
			problems.append("%s: %s" % [bar_name, problem])
	var ratios: Dictionary[String, float] = {
		"marker_alpha": marker_alpha,
		"immune_ring_arc_ratio": immune_ring_arc_ratio,
		"shimmer_width": shimmer_width,
		"cast_danger_from": cast_danger_from,
		"danger_pulse_min_alpha": danger_pulse_min_alpha,
		"exhausted_brightness": exhausted_brightness,
	}
	for value_name in ratios:
		var value := ratios[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	var positive_values: Dictionary[String, float] = {
		"marker_radius": marker_radius,
		"immune_ring_radius": immune_ring_radius,
		"immune_ring_width": immune_ring_width,
		"deflect_spark_s": deflect_spark_s,
		"spark_size": spark_size,
		"complete_flash_ms": complete_flash_ms,
		"interrupt_fade_ms": interrupt_fade_ms,
		"shatter_s": shatter_s,
		"exhausted_fps": exhausted_fps,
		"exhausted_spark_s": exhausted_spark_s,
		"last_seconds_shake_ms": last_seconds_shake_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"immune_ring_spin_hz": immune_ring_spin_hz,
		"shimmer_speed": shimmer_speed,
		"deflect_spark_speed": deflect_spark_speed,
		"danger_pulse_hz": danger_pulse_hz,
		"last_seconds": last_seconds,
		"last_seconds_shake_px": last_seconds_shake_px,
		"last_seconds_blink_hz": last_seconds_blink_hz,
		"shatter_speed": shatter_speed,
		"exhausted_spark_speed": exhausted_spark_speed,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if deflect_spark_amount < 0 or shatter_amount < 0 or exhausted_spark_amount < 0:
		problems.append("Funkenmengen müssen mindestens 0 sein.")
	if exhausted_font_size_px <= 0 or circle_points < 8:
		problems.append("exhausted_font_size_px > 0 und circle_points >= 8 nötig.")
	if immune_text.is_empty() or exhausted_text.is_empty():
		problems.append("immune_text und exhausted_text dürfen nicht leer sein.")
	return problems
