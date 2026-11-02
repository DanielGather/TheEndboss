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
## Farbe der Aura. Referenzwert (color): 0x33cc44.
@export var color: Color = Color8(0x33, 0xcc, 0x44)
## Deckkraft der Aura (größer als 0, höchstens 1). Referenzwert (alpha): 0.45.
@export var alpha: float = 0.45
## Zeichenreihenfolge (`z_index`). Negativ: unter der Spielfigur, damit sie sichtbar über der Aura
## steht statt vom halbtransparenten Kreis verblasst zu wirken. Referenzwert (zIndex): -1.
@export var z_index: int = -1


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
	return problems
