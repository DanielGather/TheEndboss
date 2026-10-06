class_name FirewaveConfig
extends Resource
## Die freischaltbare Fähigkeit "Feuerwelle": ein periodischer Flammenstoß rund um die Figur
## (FIREWAVE_CONFIG in firewave.config.ts in TheIdle). Jeder Aspekt der Mechanik hat seinen eigenen
## Abschnitt (Regel 8). **Schaden (Regel 9):** In der Referenz steht `baseDamage` als
## `STAT_RANGES.attackDamage.default`; hier ist es ein Vielfaches des Basiswerts von `attack_damage`
## (`base_damage_factor`, 1 = der Basiswert), damit der Schaden wie beim Feuerball mit dem
## Charakterwert wächst und ein geänderter Basiswert ihn mitnimmt.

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


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_positive_problems("base_damage_factor", base_damage_factor)
	)
	problems.append_array(ConfigChecks.find_positive_problems("base_cooldown_ms", base_cooldown_ms))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("ring_thickness_px", ring_thickness_px)
	)
	if fade_duration_ms < 0:
		problems.append("fade_duration_ms muss mindestens 0 sein (ist %d)." % fade_duration_ms)
	return problems
