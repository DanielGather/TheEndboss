class_name PlayerPower
extends RefCounted
## Die Spielerstärke (`computePlayerPower`, PRD_Dungeon_Skalierung 11.1): Aus den Endwerten und der
## Fähigkeit, mit der der Lauf beginnt (der Feuerball, ohne Upgrades), wird
##   DPS = Schaden mal Krit-Faktor mal Projektile / Abklingzeit (Sekunden),
##   EHP = (max. Leben + Regeneration mal Fenster) mal (1 + Lebensraub mal Gewicht),
##   Power = DPS hoch Gewicht mal EHP hoch Gewicht, auf den Standard-Charakter normiert.
## Reine Funktion (Regel 5); jede Zahl der Formel steht in der `PowerConfig`.


## Die Stärke dieser Endwerte. `reference_stats` sind die Endwerte des Standard-Charakters ohne
## Ausrüstung (die Basis der Normierung).
static func compute(
	final_stats: FinalStats,
	reference_stats: FinalStats,
	ability_def: AbilityDef,
	character_config: CharacterConfig,
	config: PowerConfig
) -> PlayerPowerResult:
	var measured := _measure(final_stats, ability_def, character_config, config)
	var power := measured.power
	if config.normalize_to_default_character:
		var reference_power := (
			_measure(reference_stats, ability_def, character_config, config).power
		)
		power = power / reference_power * config.normalized_value
	return PlayerPowerResult.create(
		snappedf(power, config.display_rounding), measured.dps, measured.ehp
	)


## Der Schaden, den ein Treffer des Feuerballs ohne Upgrades im Mittel macht (mit Krit).
static func get_expected_hit_damage(
	final_stats: FinalStats, ability_def: AbilityDef, character_config: CharacterConfig
) -> float:
	var character_stats := AbilityCharacterStats.from_final_stats(final_stats, character_config)
	var ability_stats := AbilityStats.compute(
		ability_def, character_stats, [] as Array[AbilityUpgradeEffect]
	)
	return ability_stats.damage_per_hit * _get_crit_factor(character_stats)


static func _get_crit_factor(character_stats: AbilityCharacterStats) -> float:
	return 1.0 + character_stats.crit_chance * (character_stats.crit_damage - 1.0)


## Dps, EHP und der Rohwert der Power (noch nicht normiert, `power` ist hier der Rohwert).
static func _measure(
	final_stats: FinalStats,
	ability_def: AbilityDef,
	character_config: CharacterConfig,
	config: PowerConfig
) -> PlayerPowerResult:
	var character_stats := AbilityCharacterStats.from_final_stats(final_stats, character_config)
	var ability_stats := AbilityStats.compute(
		ability_def, character_stats, [] as Array[AbilityUpgradeEffect]
	)
	var crit_factor := _get_crit_factor(character_stats)
	var shots_per_second := ability_stats.projectiles.size() / (ability_stats.cooldown_ms / 1000.0)
	var dps := ability_stats.damage_per_hit * crit_factor * shots_per_second

	var health := final_stats.max_hp.total + final_stats.hp_regen.total * config.regen_window_sec
	var ehp := health * (1.0 + final_stats.lifesteal.total * config.lifesteal_weight)
	return PlayerPowerResult.create(
		pow(dps, config.dps_weight) * pow(ehp, config.ehp_weight), dps, ehp
	)
