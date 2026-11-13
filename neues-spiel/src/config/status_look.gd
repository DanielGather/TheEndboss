class_name StatusLook
extends Resource
## Die Optik der Zustände im Kampf gegen den Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 9.9):
## Seelenhunger am Boss (kräftigere Tönung und ein kreisender Funke je Stapel, Zähler neben der
## Leiste, der beim neuen Stapel aufblitzt) und Seelenbrand an der Figur (violetter, pulsierender
## Schimmer, aufsteigende Funken, Symbol mit Restzeit). Nur Optik.

@export_group("Seelenhunger am Boss")
## Farbe, zu der der Körper je Stapel kräftiger getönt wird.
@export var hunger_tint_color: Color = Color("3fe0c5")
## Anteil der Tönung je Stapel (0,08 = 8 % je Stapel, bei 5 Stapeln 40 %).
@export var hunger_tint_per_stack: float = 0.08
## Farbe der kreisenden Funken (einer je Stapel).
@export var hunger_spark_color: Color = Color("d6fff5")
## Abstand der kreisenden Funken von der Körpermitte.
@export var hunger_spark_orbit_radius: float = 70.0
## Größe eines kreisenden Funkens (Radius in Einheiten).
@export var hunger_spark_size: float = 4.0
## Umläufe der Funken pro Sekunde.
@export var hunger_spark_orbit_hz: float = 0.4

@export_group("Seelenhunger-Zähler")
## Farbe des Symbols (Kreis) des Zählers.
@export var hunger_badge_color: Color = Color("3fe0c5")
## Lage des Zählers relativ zur Körpermitte (neben der Boss-Leiste).
@export var hunger_badge_offset: Vector2 = Vector2(80.0, -100.0)
## Radius des Symbols.
@export var hunger_badge_radius: float = 12.0
## Farbe des äußeren Rings um das Symbol des Zählers (zur besseren Erkennung).
@export var hunger_badge_ring_color: Color = Color("d6fff5")
## Text des Zählers; `%d` ist die Zahl der Stapel.
@export var hunger_badge_format: String = "%d"
## Schrift der Zahlen in beiden Symbolen (Hunger und Seelenbrand).
@export var badge_font: Font
## Größe der Schrift in Pixeln.
@export var badge_font_size_px: int = 14
## Breite des äußeren Rings um beide Symbole in Einheiten.
@export var badge_ring_width: float = 2.0
## Punkte, aus denen der äußere Ring gebaut wird.
@export var badge_ring_points: int = 32
## Farbe der Schrift.
@export var badge_font_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Aufblitzen beim neuen Stapel: größte Skalierung.
@export var badge_flash_scale: float = 1.5
## Dauer des Aufblitzens in Millisekunden.
@export var badge_flash_ms: float = 200.0

@export_group("Seelenbrand an der Figur")
## Farbe des Schimmers, der Funken und des Symbols (kaltes Violett).
@export var soulburn_color: Color = Color("9a6bff")
## Radius des Schimmers um die Figur.
@export var soulburn_glow_radius: float = 30.0
## Größte Deckkraft des Schimmers (0 bis 1).
@export var soulburn_glow_alpha: float = 0.35
## Wie oft der Schimmer pro Sekunde pulsiert.
@export var soulburn_pulse_hz: float = 2.0
## Aufsteigende Funken (0 = keine).
@export var soulburn_spark_amount: int = 8
## Tempo, mit dem die Funken aufsteigen (Einheiten pro Sekunde).
@export var soulburn_spark_speed: float = 30.0
## Lebensdauer eines Funkens in Sekunden.
@export var soulburn_spark_lifetime_s: float = 0.8
## Größe eines Funkens in Einheiten.
@export var soulburn_spark_size: float = 4.0
## Lage des Symbols relativ zur Figur (an ihrer Lebensleiste).
@export var soulburn_badge_offset: Vector2 = Vector2(60.0, -60.0)
## Radius des Symbols.
@export var soulburn_badge_radius: float = 10.0
## Farbe des äußeren Rings um das Symbol des Seelenbrands.
@export var soulburn_badge_ring_color: Color = Color("e3d6ff")
## Text der Restzeit; `%d` sind die aufgerundeten Sekunden (nur die Zahl, sie zählt herunter).
@export var soulburn_badge_format: String = "%d"

@export_group("Berserker")
## Tönung des Körpers, solange der Berserker läuft (`modulate`, mal der Tönung des Seelenhungers).
@export var berserk_body_color: Color = Color(1.0, 0.45, 0.45)
## Die Zauberleiste des Berserkers über dem Boss (rot).
@export var berserk_cast_bar: HealthBarConfig
## Farbe der Arena beim fertigen Zauber; das Alpha ist die größte Deckkraft.
@export var berserk_tint_color: Color = Color(Color("7a0f1e"), 0.45)
## Stärke des Kamerawackelns beim Start in Einheiten (0 = kein Wackeln).
@export var berserk_shake_px: float = 6.0
## Dauer des Kamerawackelns beim Start in Millisekunden.
@export var berserk_shake_ms: float = 400.0
## Farbe des Blitzes über der ganzen Arena, wenn der Zauber fertig ist.
@export var berserk_flash_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## Dauer dieses Blitzes in Millisekunden.
@export var berserk_flash_ms: float = 150.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var ratios: Dictionary[String, float] = {
		"hunger_tint_per_stack": hunger_tint_per_stack,
		"soulburn_glow_alpha": soulburn_glow_alpha,
	}
	for value_name in ratios:
		var value := ratios[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	var positive_values: Dictionary[String, float] = {
		"hunger_spark_size": hunger_spark_size,
		"hunger_badge_radius": hunger_badge_radius,
		"badge_flash_scale": badge_flash_scale,
		"badge_flash_ms": badge_flash_ms,
		"soulburn_glow_radius": soulburn_glow_radius,
		"soulburn_badge_radius": soulburn_badge_radius,
		"soulburn_spark_lifetime_s": soulburn_spark_lifetime_s,
		"soulburn_spark_size": soulburn_spark_size,
		"badge_ring_width": badge_ring_width,
		"berserk_flash_ms": berserk_flash_ms,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"hunger_spark_orbit_radius": hunger_spark_orbit_radius,
		"hunger_spark_orbit_hz": hunger_spark_orbit_hz,
		"soulburn_pulse_hz": soulburn_pulse_hz,
		"soulburn_spark_speed": soulburn_spark_speed,
		"berserk_shake_px": berserk_shake_px,
		"berserk_shake_ms": berserk_shake_ms,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if badge_font_size_px <= 0 or soulburn_spark_amount < 0:
		problems.append("badge_font_size_px > 0 und soulburn_spark_amount >= 0 nötig.")
	if hunger_badge_format.count("%d") != 1 or soulburn_badge_format.count("%d") != 1:
		problems.append("hunger_badge_format und soulburn_badge_format brauchen genau ein %d.")
	if badge_font == null:
		problems.append("badge_font fehlt.")
	if badge_ring_points < 8:
		problems.append("badge_ring_points muss mindestens 8 sein (ist %d)." % badge_ring_points)
	if berserk_cast_bar == null:
		problems.append("berserk_cast_bar fehlt.")
	else:
		for problem in berserk_cast_bar.validate():
			problems.append("berserk_cast_bar: %s" % problem)
	return problems
