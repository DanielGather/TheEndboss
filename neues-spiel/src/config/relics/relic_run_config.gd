class_name RelicRunConfig
extends Resource
## Die festen Werte der Relikt-Verhalten im Dungeon (PRD_Relikte_Katalog 3 und 7): was nicht
## gewürfelt wird, je Relikt eine Gruppe. Die gewürfelten Stärken kommen über die `RunModifiers`.

@export_group("Zwillingsdocht")
## Verzögerung des zweiten Schusses in Millisekunden.
@export var twin_wick_delay_ms: float = 90.0
## Winkelversatz des zweiten Schusses in Grad (damit beide sichtbar sind).
@export var twin_wick_angle_offset_deg: float = 6.0

@export_group("Aschekrone")
## Wie lange der brennende Boden liegt (Sekunden).
@export var ash_crown_duration_s: float = 2.0
## Abstand der Schadens-Takte (Sekunden).
@export var ash_crown_tick_s: float = 0.5
## Radius des Bodens als Anteil am Radius der Welle.
@export var ash_crown_radius_factor: float = 0.6
## Höchstens so viele Flächen gleichzeitig (die älteste geht zuerst).
@export var ash_crown_max_active_fields: int = 6
## Farbe der Fläche (additiv gezeichnet, Alpha = Deckkraft).
@export var ash_crown_color: Color = Color(1.0, 0.45, 0.1, 0.28)

@export_group("Seelenkette")
## Reichweite des Sprungs zum nächsten anderen Gegner (Pixel).
@export var spark_chain_range_px: float = 200.0

@export_group("Herz des Vulkans")
## Radius der Explosion (Pixel).
@export var vulcan_radius_px: float = 70.0
## Schaden als Anteil am aktuellen Feuerball-Schaden (ohne Krit).
@export var vulcan_damage_factor: float = 0.5
## Höchstens so tief lösen Explosionen weitere aus.
@export var vulcan_max_chain_depth: int = 3
## Höchstens so viele Explosionen je Sekunde (überzählige verfallen).
@export var vulcan_max_explosions_per_second: int = 25
## Farbe des Rings.
@export var vulcan_color: Color = Color(1.0, 0.55, 0.15, 0.8)
## Wie lange der Ring zu sehen ist (Millisekunden).
@export var vulcan_ring_ms: float = 260.0

@export_group("Zeitsand")
## Abstand der Auslösungen (Sekunden).
@export var time_sand_interval_s: float = 60.0
## Erste Auslösung nach so vielen Sekunden.
@export var time_sand_first_after_s: float = 60.0
## Tempo der Gegner und ihrer Geschosse während der Zeitlupe (0 bis 1).
@export_range(0.0, 1.0, 0.05) var time_sand_enemy_speed_factor: float = 0.4
## Tönung des Bildschirms während der Zeitlupe.
@export var time_sand_tint: Color = Color(0.85, 0.7, 0.4, 0.18)


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"ash_crown_duration_s",
		"ash_crown_tick_s",
		"ash_crown_radius_factor",
		"spark_chain_range_px",
		"vulcan_radius_px",
		"vulcan_damage_factor",
		"vulcan_ring_ms",
		"time_sand_interval_s",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for count_name: String in [
		"ash_crown_max_active_fields", "vulcan_max_chain_depth", "vulcan_max_explosions_per_second"
	]:
		if int(get(count_name)) < 1:
			problems.append("%s muss mindestens 1 sein." % count_name)
	return problems
