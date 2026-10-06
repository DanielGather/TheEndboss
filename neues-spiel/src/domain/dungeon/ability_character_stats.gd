class_name AbilityCharacterStats
extends RefCounted
## Die Charakterwerte, die eine Fähigkeit des Dungeons braucht (`AbilityCharacterStats` in
## computeEffectiveAbilityStats.ts in TheIdle): Angriffsschaden, Krit-Chance, Krit-Schaden,
## Abklingzeit-Verringerung und Lebensraub (Regel 9: Alle Zahlen kommen aus den Endwerten, nie aus
## einer Fähigkeits-Config). Dazu der Basiswert des Angriffsschadens (`STAT_RANGES.attackDamage.
## default` der Referenz, importiert die Funktion dort selbst; hier ein Parameter, Regel 5): Er ist
## die Bezugsgröße der Schadensskalierung. Nach `create` wird das Objekt nie verändert; ändern sich
## die Endwerte (`GameState.stats_changed`), entsteht ein neues.

## Angriffsschaden (`attack_damage`).
var attack_damage: float
## Chance auf einen kritischen Treffer, 0 bis 1 (`crit_chance`).
var crit_chance: float
## Faktor eines kritischen Treffers, 2 = 200 % (`crit_damage`).
var crit_damage: float
## Abklingzeit-Verringerung, 0 bis 1 (`cooldown_reduction`).
var cooldown_reduction: float
## Lebensraub, 0 bis 1 (`lifesteal`).
var lifesteal: float
## Der Basiswert des Angriffsschadens (`CharacterConfig.attack_damage.default_value`), größer als 0.
var attack_damage_baseline: float


static func create(
	attack_damage_value: float,
	crit_chance_value: float,
	crit_damage_factor: float,
	reduction: float,
	lifesteal_value: float,
	baseline: float
) -> AbilityCharacterStats:
	assert(baseline > 0.0, "Der Basiswert des Angriffsschadens ist positiv: %f" % baseline)
	var stats := AbilityCharacterStats.new()
	stats.attack_damage = attack_damage_value
	stats.crit_chance = crit_chance_value
	stats.crit_damage = crit_damage_factor
	stats.cooldown_reduction = reduction
	stats.lifesteal = lifesteal_value
	stats.attack_damage_baseline = baseline
	return stats


## Die Werte aus den Endwerten des Charakters (jeweils der begrenzte `total`); der Basiswert des
## Angriffsschadens kommt aus der `CharacterConfig`.
static func from_final_stats(
	final_stats: FinalStats, character_config: CharacterConfig
) -> AbilityCharacterStats:
	return create(
		final_stats.attack_damage.total,
		final_stats.crit_chance.total,
		final_stats.crit_damage.total,
		final_stats.cooldown_reduction.total,
		final_stats.lifesteal.total,
		character_config.attack_damage.default_value
	)


## Wie viel mal der Basiswert der Charakter an Angriffsschaden hat: Mit diesem Faktor wird der
## Grundschaden jeder Fähigkeit multipliziert (PRD 5.2: "nicht direkt attackDamage als Ersatz,
## sondern als Multiplikator").
func get_damage_scale() -> float:
	return attack_damage / attack_damage_baseline
