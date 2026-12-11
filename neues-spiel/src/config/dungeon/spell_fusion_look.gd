class_name SpellFusionLook
extends Resource
## Wie zwei Verschmelzungen aussehen (PRD Karten, Builds und Entwicklungen 9.5), nur Optik, keine
## Spielwerte. Sonnenkorona: Bei jedem Takt des Mantels schießen kurze Glutstrahlen von der Figur zu
## jedem Getroffenen, die Figur glüht kurz wie eine Sonne auf. Feuerdrachen: Bei jedem Einschlag
## läuft ein Glutring bis an den Rand der Fläche, und ein Feuergeist bricht aus dem Krater, steigt
## im Bogen auf und zerstiebt in Funken. „Blitzen verringern“ dämpft Licht und Glühen. Eine Instanz
## in `SpellFusionEffect.look`; ohne sie gelten diese Vorgaben.

@export_group("Sonnenkorona")
## So lange leuchtet ein Strahl in Millisekunden (größer als 0); kürzer als ein Takt des Mantels.
@export var ray_ms: float = 200.0
## Anteil von `ray_ms`, in dem der Strahl bis zum Ziel wächst, 0 bis 1.
@export var ray_grow_share: float = 0.3
## Breite des hellen Kerns eines Strahls in Einheiten (größer als 0).
@export var ray_core_width_px: float = 4.0
## Breite des Glühens um den Kern in Einheiten (größer als 0).
@export var ray_glow_width_px: float = 16.0
## Abstand des Strahlbeginns von der Mitte der Figur in Einheiten (ab 0).
@export var ray_start_px: float = 12.0
## Farbe des Strahls (außen).
@export var ray_color: Color = Color(1.0, 0.62, 0.2, 0.95)
## Farbe der heißen Mitte des Strahls.
@export var ray_hot_color: Color = Color(1.0, 0.95, 0.75, 1.0)
## Höchstens so viele Strahlen gleichzeitig (mindestens 1); mehr Getroffene zeigen keinen eigenen.
@export var max_rays: int = 12
## Radius des Sonnenglühens um die Figur bei einem Takt in Einheiten (ab 0).
@export var sun_radius_px: float = 48.0
## Farbe des Sonnenglühens (Alpha = Deckkraft).
@export var sun_color: Color = Color(1.0, 0.72, 0.3, 0.55)
## Funken je Strahl am Ziel (ab 0).
@export var ray_spark_count: int = 3

@export_group("Feuerdrachen")
## So lange steigt ein Feuergeist auf, in Millisekunden (größer als 0).
@export var drake_ms: float = 380.0
## So hoch steigt er über den Krater, in Einheiten (ab 0).
@export var drake_rise_px: float = 110.0
## So weit schwingt sein Bogen zur Seite, in Einheiten (ab 0).
@export var drake_swing_px: float = 34.0
## Radius seines Körpers in Einheiten (größer als 0).
@export var drake_body_radius_px: float = 11.0
## Höhe der Flammenspitze über dem Körper als Vielfaches seines Radius (ab 0).
@export var drake_flame_share: float = 1.6
## Farbe des Körpers.
@export var drake_body_color: Color = Color(1.0, 0.5, 0.16, 0.95)
## Farbe des hellen Inneren.
@export var drake_core_color: Color = Color(1.0, 0.9, 0.6, 1.0)
## Radius des Glühens um den Geist in Einheiten (ab 0).
@export var drake_glow_radius_px: float = 34.0
## Farbe des Glühens und des Schweifs (Alpha = Deckkraft).
@export var drake_glow_color: Color = Color(1.0, 0.42, 0.1, 0.5)
## Breite des Schweifs am Körper in Einheiten (ab 0).
@export var drake_tail_width_px: float = 10.0
## Glieder des Schweifs (mindestens 2).
@export var drake_tail_points: int = 8
## So lange läuft der Glutring bis an den Rand der Fläche, in Millisekunden (größer als 0).
@export var ring_ms: float = 260.0
## Farbe des Glutrings.
@export var ring_color: Color = Color(1.0, 0.55, 0.18, 0.9)
## Breite des Glutrings in Einheiten (größer als 0).
@export var ring_width_px: float = 5.0
## Funken, wenn der Geist zerstiebt, und beim Ausbruch aus dem Krater (ab 0).
@export var drake_spark_count: int = 10
## Höchstens so viele Feuergeister gleichzeitig (mindestens 1).
@export var max_drakes: int = 6

@export_group("Licht und Funken")
## Lichter gleichzeitig (ab 0): eins je Takt der Korona, eins je Feuergeist.
@export var max_lights: int = 4
## Radius eines Lichts in Einheiten (größer als 0).
@export var light_radius_px: float = 110.0
## Stärke eines Lichts (ab 0). „Blitzen verringern“ dämpft sie.
@export var light_energy: float = 1.1
## Höchstens so viele Funken gleichzeitig (mindestens 1).
@export var max_sparks: int = 80
## Tempo der Funken in Einheiten je Sekunde (ab 0).
@export var spark_speed_px_per_s: float = 150.0
## Lebensdauer eines Funkens in Millisekunden (größer als 0).
@export var spark_life_ms: float = 320.0
## Breite eines Funkens in Einheiten (größer als 0).
@export var spark_width_px: float = 2.0
## Farbe der Funken.
@export var spark_color: Color = Color(1.0, 0.78, 0.4, 1.0)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for field: String in [
		"ray_ms",
		"ray_core_width_px",
		"ray_glow_width_px",
		"drake_ms",
		"drake_body_radius_px",
		"ring_ms",
		"ring_width_px",
		"light_radius_px",
		"spark_life_ms",
		"spark_width_px",
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field)))
	for field: String in [
		"ray_start_px",
		"sun_radius_px",
		"drake_rise_px",
		"drake_swing_px",
		"drake_flame_share",
		"drake_glow_radius_px",
		"drake_tail_width_px",
		"light_energy",
		"spark_speed_px_per_s",
	]:
		var amount: float = get(field)
		if not is_finite(amount) or amount < 0.0:
			problems.append("%s darf nicht negativ sein (ist %s)." % [field, amount])
	if not (ray_grow_share >= 0.0 and ray_grow_share <= 1.0):
		problems.append("ray_grow_share muss zwischen 0 und 1 liegen (ist %s)." % ray_grow_share)
	for field: String in ["max_rays", "max_drakes", "max_sparks"]:
		if int(get(field)) < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [field, get(field)])
	if drake_tail_points < 2:
		problems.append("drake_tail_points muss mindestens 2 sein (ist %d)." % drake_tail_points)
	for field: String in ["ray_spark_count", "drake_spark_count", "max_lights"]:
		if int(get(field)) < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [field, get(field)])
	return problems
