class_name FlameCloakConfig
extends Resource
## Die freischaltbare Fähigkeit "Flammenmantel": eine passive Dauerschaden-Aura um die Figur
## (FLAME_CLOAK_CONFIG in flamecloak.config.ts in TheIdle). Jeder Aspekt hat seinen eigenen
## Abschnitt (Regel 8). **Schaden (Regel 9):** In der Referenz steht `baseDamagePerTick` als
## `STAT_RANGES.attackDamage.default * 0.35`; hier ist es ein Vielfaches des Basiswerts von
## `attack_damage` (`base_damage_per_tick_factor`), damit der Schaden mit dem Charakterwert wächst.

@export_group("Upgrades")
## Tags, Lebensraub-Koeffizient und Zusatzprojektile dieser Fähigkeit.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Schaden")
## Schaden je Tick als Vielfaches des Basiswerts von `attack_damage` (größer als 0). Bewusst
## niedriger als ein Feuerball-Treffer, weil die Aura mehrfach pro Sekunde tickt. Referenzwert
## (baseDamagePerTick): 0,35 mal der Basiswert.
@export var base_damage_per_tick_factor: float = 0.35

@export_group("Zeit")
## Zeit zwischen zwei Ticks in Millisekunden, vor `cooldown_reduction`. Referenzwert
## (baseTickIntervalMs): 500.
@export var base_tick_interval_ms: float = 500.0

@export_group("Form")
## Radius der Aura in Einheiten (wächst durch "Flammenmantel: größerer Radius"). Referenzwert
## (radiusPx): 200.
@export var radius_px: float = 200.0

@export_group("Darstellung")
## Farbe der Fläche. Referenz (color): 0x33cc44 (grün); hier Feuerfarbe, damit der Mantel zum
## Feuersturm passt, der aus ihm entsteht.
@export var color: Color = Color("ff7a2a")
## Deckkraft der Fläche (größer als 0, höchstens 1). Referenz (alpha): 0.45; sehr niedrig, weil
## Ring, Flammen und Glut ihre eigene Füllung mitbringen.
@export var alpha: float = 0.08
## Zeichenreihenfolge (`z_index`). Negativ: unter der Spielfigur, damit sie sichtbar über der Aura
## steht statt vom halbtransparenten Kreis verblasst zu wirken. Referenzwert (zIndex): -1.
@export var z_index: int = -1
## Ring, kreisende Flammen und Glut in der Fläche (dieselbe Optik wie der Feuersturm).
@export var visuals: FirestormVisuals = FirestormVisuals.new()

@export_group("Wandlungen (Optik)")
## Farbe der Glut an einem voll aufgeheizten Gegner (Wandlung Aufheizen; Alpha = Deckkraft).
@export var heat_glow_color: Color = Color(1.0, 0.45, 0.1, 0.85)
## Radius der Glut an einem voll aufgeheizten Gegner in Einheiten (größer als 0). Beispiel: 42.
@export var heat_glow_radius_px: float = 42.0
## Farbe einer Explosion (Wandlung Leichenzünder; Alpha = Deckkraft am Anfang).
@export var explosion_color: Color = Color(1.0, 0.6, 0.2, 0.9)
## Dauer einer Explosion in Millisekunden (größer als 0). Beispiel: 350.
@export var explosion_duration_ms: float = 350.0
## Zeichenreihenfolge der Explosionen, über den Gegnern. Beispiel: 2800.
@export var explosion_z_index: int = 2800


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	problems.append_array(
		ConfigChecks.find_positive_problems(
			"base_damage_per_tick_factor", base_damage_per_tick_factor
		)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("base_tick_interval_ms", base_tick_interval_ms)
	)
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	if not is_finite(alpha) or alpha <= 0.0 or alpha > 1.0:
		problems.append("alpha muss größer als 0 und höchstens 1 sein (ist %s)." % alpha)
	if visuals == null:
		problems.append("visuals fehlt.")
	else:
		for visuals_problem in visuals.validate():
			problems.append("visuals: %s" % visuals_problem)
	for property_name: String in ["heat_glow_radius_px", "explosion_duration_ms"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(property_name, get(property_name))
		)
	return problems
