class_name FirewaveConfig
extends Resource
## Die freischaltbare Fähigkeit "Feuerwelle": ein periodischer Flammenstoß rund um die Figur
## (FIREWAVE_CONFIG in firewave.config.ts in TheIdle). Jeder Aspekt der Mechanik hat seinen eigenen
## Abschnitt (Regel 8). **Schaden (Regel 9):** In der Referenz steht `baseDamage` als
## `STAT_RANGES.attackDamage.default`; hier ist es ein Vielfaches des Basiswerts von `attack_damage`
## (`base_damage_factor`, 1 = der Basiswert), damit der Schaden wie beim Feuerball mit dem
## Charakterwert wächst und ein geänderter Basiswert ihn mitnimmt.

@export_group("Upgrades")
## Tags, Lebensraub-Koeffizient und Zusatzprojektile dieser Fähigkeit.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Schaden")
## Grundschaden als Vielfaches des Basiswerts von `attack_damage` (größer als 0). Referenzwert
## (baseDamage): 1 mal der Basiswert.
@export var base_damage_factor: float = 1.0

@export_group("Zeit")
## Zeit zwischen zwei Pulsen in Millisekunden, vor `cooldown_reduction`. Referenzwert
## (baseCooldownMs): 4000.
@export var base_cooldown_ms: float = 4000.0

@export_group("Form")
## Reichweite des Pulses um die Figur in Einheiten. Referenzwert (radiusPx): 220.
@export var radius_px: float = 220.0

@export_group("Darstellung")
## Farbe des Rings. Referenzwert (color): 0xff6a00.
@export var color: Color = Color8(0xff, 0x6a, 0x00)
## Dicke des Rings in Einheiten. Referenzwert (ringThicknessPx): 6.
@export var ring_thickness_px: float = 6.0
## Dauer des Ausblendens in Millisekunden. Referenzwert (fadeDurationMs): 500.
@export var fade_duration_ms: int = 500
## Deckkraft des Rings beim Erscheinen, 0 bis 1. In der Referenz fest im Code (`alpha` des Strichs
## in FirewaveController.spawnRing): 0,8.
@export_range(0.0, 1.0, 0.01) var ring_alpha: float = 0.8
## Um wie viel der Ring beim Ausblenden wächst (0,15 = am Ende 15 % größer, Strich mitgewachsen). In
## der Referenz fest im Code (`1 + progress * 0.15` in advanceRings): 0,15.
@export var ring_growth: float = 0.15

@export_group("Flammenwelle")
## Dauer, in der die Welle von der Figur bis zum Radius des Pulses läuft, in Millisekunden
## (größer als 0). Beispiel: 300.
@export var expand_ms: float = 300.0
## Breite des Flammenbandes hinter der Wellenfront in Einheiten (größer als 0). Es füllt den Ring
## ohne Lücken. Beispiel: 70.
@export var band_width_px: float = 70.0
## Deckkraft des Bandes beim Erscheinen, 0 bis 1. Beispiel: 0,35.
@export_range(0.0, 1.0, 0.01) var band_alpha: float = 0.35
## Abstand der Flammenpartikel entlang der Front in Einheiten (größer als 0); kleiner = dichter,
## so bleibt rundherum keine Lücke. Beispiel: 9.
@export var particle_spacing_px: float = 9.0
## Größe eines Flammenpartikels in Einheiten (größer als 0). Beispiel: 8.
@export var particle_size_px: float = 8.0
## Farbe der Partikel (heller als der Ring).
@export var particle_color: Color = Color("ffb23a")

@export_group("Wandlungen (Optik)")
## Farbe des hellen Druckrings vor der Front (Wandlung Druckwelle).
@export var shockwave_ring_color: Color = Color(1.0, 0.95, 0.8, 0.85)
## Dicke des Druckrings in Einheiten (größer als 0). Beispiel: 4.
@export var shockwave_ring_width_px: float = 4.0
## So weit läuft der Druckring der Front voraus, in Einheiten (mindestens 0). Beispiel: 14.
@export var shockwave_ring_lead_px: float = 14.0
## Farbe des zurücklaufenden Rings (Wandlung Nachhall).
@export var echo_color: Color = Color("ffd36b")


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	problems.append_array(
		ConfigChecks.find_positive_problems("base_damage_factor", base_damage_factor)
	)
	problems.append_array(ConfigChecks.find_positive_problems("base_cooldown_ms", base_cooldown_ms))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("ring_thickness_px", ring_thickness_px)
	)
	problems.append_array(ConfigChecks.find_range_problems("ring_alpha", ring_alpha, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_non_negative_problems("ring_growth", ring_growth))
	for property_name: String in [
		"expand_ms", "band_width_px", "particle_spacing_px", "particle_size_px"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	problems.append_array(ConfigChecks.find_range_problems("band_alpha", band_alpha, 0.0, 1.0))
	problems.append_array(
		ConfigChecks.find_positive_problems("shockwave_ring_width_px", shockwave_ring_width_px)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("shockwave_ring_lead_px", shockwave_ring_lead_px)
	)
	if fade_duration_ms < 0:
		problems.append("fade_duration_ms muss mindestens 0 sein (ist %d)." % fade_duration_ms)
	return problems
