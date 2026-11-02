class_name AbilityDef
extends Resource
## Die Basiswerte der Basis-Fähigkeit, des Feuerballs (`AbilityDef` in abilityTypes.ts und
## `DUNGEON_ABILITY_DEFS.fireball` in dungeon-abilities.config.ts in TheIdle). Eigene, vom
## Boss-Kampf unabhängige Balance-Achse. Die drei freischaltbaren Fähigkeiten haben je eine eigene
## Config (`FirewaveConfig`, `FlameCloakConfig`, `MeteorShowerConfig`).
##
## **Schaden (Regel 9):** In der Referenz steht `baseDamage` als `STAT_RANGES.attackDamage.default`.
## Damit der Dungeon-Feuerball immer so stark ist wie der Boss-Feuerball (ein Treffer =
## `attack_damage`), steht hier kein fester Schaden, sondern ein Vielfaches des Basiswerts
## (`base_damage_factor`, 1 = der Basiswert). Ändert sich der Basiswert in der `CharacterConfig`,
## ändert sich der Schaden mit. `behavior` und `aoeRadiusPx` der Referenz liest nichts; sie sind
## nicht portiert (NOTES.md).

@export_group("Upgrades")
## Tags, Lebensraub-Koeffizient und Zusatzprojektile dieser Fähigkeit.
@export var traits: AbilityTraits = AbilityTraits.new()

@export_group("Anzeige")
## Name im Spiel. Referenzwert (name): "Feuerball".
@export var display_name: String = ""
## Beschreibung im Spiel. Referenzwert (description): "Feuert automatisch auf den nächsten Gegner
## in Reichweite."
@export_multiline var description: String = ""
## Symbol (ein Emoji oder Zeichen). Referenzwert (icon): "🔥".
@export var icon: String = ""

@export_group("Schaden")
## Grundschaden als Vielfaches des Basiswerts von `attack_damage` (größer als 0). Der Schaden eines
## Treffers ist dieser Wert mal `attack_damage` des Charakters geteilt durch den Basiswert, plus
## die Upgrades (siehe `AbilityStats`). Referenzwert (baseDamage): 1 mal der Basiswert.
@export var base_damage_factor: float = 1.0

@export_group("Zeit")
## Zeit zwischen automatischen Schüssen in Millisekunden, vor `cooldown_reduction` und den
## Upgrades. Referenzwert (baseCooldownMs): 500.
@export var base_cooldown_ms: float = 500.0

@export_group("Reichweite")
## Maximale Reichweite der Zielsuche in Einheiten (größer als 0). Referenzwert (baseRangePx): 750.
@export var base_range_px: float = 750.0
## Fluggeschwindigkeit in Einheiten pro Sekunde; 0 = sofort (Hitscan). Referenzwert
## (projectileSpeedPx): 700.
@export var projectile_speed_px: float = 700.0


## Der Grundschaden bei einem Basiswert des Angriffsschadens von `attack_damage_baseline`
## (`CharacterConfig.attack_damage.default_value`).
func get_base_damage(attack_damage_baseline: float) -> float:
	return base_damage_factor * attack_damage_baseline


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if traits == null:
		problems.append("traits fehlt.")
	else:
		for traits_problem in traits.validate():
			problems.append("traits: %s" % traits_problem)
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if description.is_empty():
		problems.append("description fehlt.")
	if icon.is_empty():
		problems.append("icon fehlt.")
	problems.append_array(
		ConfigChecks.find_positive_problems("base_damage_factor", base_damage_factor)
	)
	problems.append_array(ConfigChecks.find_positive_problems("base_cooldown_ms", base_cooldown_ms))
	problems.append_array(ConfigChecks.find_positive_problems("base_range_px", base_range_px))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("projectile_speed_px", projectile_speed_px)
	)
	return problems
