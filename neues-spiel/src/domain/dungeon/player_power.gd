class_name PlayerPower
extends RefCounted
## Die Spielerstärke (`computePlayerPower`, PRD_Dungeon_Skalierung 11.1): Aus den Endwerten und der
## Fähigkeit, mit der der Lauf beginnt (der Feuerball, ohne Upgrades), wird
##   DPS = Schaden mal Krit-Faktor mal Projektile / Abklingzeit (Sekunden),
##   EHP = (max. Leben + Regeneration mal Fenster) mal (1 + Lebensraub mal Gewicht),
##   Power = DPS hoch Gewicht mal EHP hoch Gewicht, auf den Standard-Charakter normiert.
## Reine Funktion (Regel 5); jede Zahl der Formel steht in der `PowerConfig`.
##
## Talente (PRD Balancing-Leiter 5.1): Die Effekte der gewählten Knoten laufen durch dieselbe
## Rechnung der Werte wie im Kampf (`AbilityStats`, Schaden, Tempo, Abklingzeit). Was sie nicht
## kennt (Brand, Splitter, Pfützen …), schätzt jeder Knoten mit `power_dps_factor` und
## `power_ehp_factor`. Die Normierung rechnet immer ohne Talente.
##
## Passivbaum (Härtung der Balancing-Leiter, 18.11.2026): Die Werte der vergebenen Knoten stecken
## in den Endwerten; die Features der Schlüsselknoten zählen wie Talente (Effekte durch dieselbe
## Rechnung, Sonderwirkungen über die Faktoren des Knotens).
##
## Stab und Runen (PRD Stäbe/Runen/Passivbaum 9.2): Nur die in der Simulation gemessenen Faktoren
## des `StaffLoadout` gehen ein, nicht die Effekte der Runen (die Formel zählte sonst jedes
## zusätzliche Geschoss als vollen Treffer). Die Normierung rechnet ohne Aufbau.


## Die Stärke dieser Endwerte mit diesen Talenten und vergebenen Knoten des Passivbaums.
## `reference_stats` sind die Endwerte des Standard-Charakters ohne Ausrüstung (die Basis der
## Normierung).
static func compute(
	final_stats: FinalStats,
	reference_stats: FinalStats,
	ability_def: AbilityDef,
	character_config: CharacterConfig,
	config: PowerConfig,
	talent_nodes: Array[MasteryNodeDef] = [],
	passive_nodes: Array[PassiveNode] = [],
	loadout: StaffLoadout = null
) -> PlayerPowerResult:
	var measured := _measure(
		final_stats, ability_def, character_config, config, talent_nodes, passive_nodes, loadout
	)
	var power := measured.power
	if config.normalize_to_default_character:
		power = power / measure_raw(reference_stats, ability_def, character_config, config)
		power *= config.normalized_value
	return PlayerPowerResult.create(
		snappedf(power, config.display_rounding), measured.dps, measured.ehp
	)


## Der Rohwert der Power (nicht normiert, nicht gerundet), z. B. für Verhältnisse zweier Figuren.
static func measure_raw(
	final_stats: FinalStats,
	ability_def: AbilityDef,
	character_config: CharacterConfig,
	config: PowerConfig,
	talent_nodes: Array[MasteryNodeDef] = [],
	passive_nodes: Array[PassiveNode] = [],
	loadout: StaffLoadout = null
) -> float:
	return (
		_measure(
			final_stats, ability_def, character_config, config, talent_nodes, passive_nodes, loadout
		)
		. power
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
	config: PowerConfig,
	talent_nodes: Array[MasteryNodeDef],
	passive_nodes: Array[PassiveNode],
	loadout: StaffLoadout
) -> PlayerPowerResult:
	var talent_effects: Array[AbilityUpgradeEffect] = []
	var dps_factor := 1.0
	var ehp_factor := 1.0
	for node in talent_nodes:
		talent_effects.append_array(node.effects)
		dps_factor *= node.power_dps_factor
		ehp_factor *= node.power_ehp_factor
	# Von den Knoten des Baums zählt als Wert nur, was zur gemessenen Fähigkeit passt; alles andere
	# (z. B. Schaden mit Flächen) steht als Schätzfaktor am Knoten.
	var ability_tags := (
		ability_def.traits.tags if ability_def.traits != null else AbilityStats.ALL_TAGS
	)
	for passive_node in passive_nodes:
		talent_effects.append_array(AbilityStats.filter_by_tags(passive_node.effects, ability_tags))
		dps_factor *= passive_node.power_dps_factor
		ehp_factor *= passive_node.power_ehp_factor
	if loadout != null:
		dps_factor *= loadout.power_dps_factor
		ehp_factor *= loadout.power_ehp_factor

	var character_stats := AbilityCharacterStats.from_final_stats(final_stats, character_config)
	var ability_stats := AbilityStats.compute(
		ability_def, character_stats, [] as Array[AbilityUpgradeEffect], null, talent_effects
	)
	var crit_factor := _get_crit_factor(character_stats)
	var shots_per_second := ability_stats.projectiles.size() / (ability_stats.cooldown_ms / 1000.0)
	var dps := ability_stats.damage_per_hit * crit_factor * shots_per_second * dps_factor

	var health := final_stats.max_hp.total + final_stats.hp_regen.total * config.regen_window_sec
	var ehp := health * (1.0 + final_stats.lifesteal.total * config.lifesteal_weight) * ehp_factor
	return PlayerPowerResult.create(
		pow(dps, config.dps_weight) * pow(ehp, config.ehp_weight), dps, ehp
	)
