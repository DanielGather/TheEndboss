extends GutTest

# Portiert aus dungeon-abilities.config.test.ts (TheIdle, features/dungeon/config/), 2 Tests, und
# aus dungeon-abilities.config.ts, dungeon-ability-upgrades.config.ts (DUNGEON_ABILITY_DEFS,
# DUNGEON_ABILITY_UPGRADE_OPTIONS), ohne weitere TS-Tests. Config-Test nach Regel 8 plus die
# Werte der Referenz: der Feuerball und alle 14 Level-up-Optionen. Die Ablehnungsfälle stehen in
# `test_dungeon_abilities_config_validation.gd`.
#
# Die zwei Referenz-Tests sichern die Kopplung des Schadens an den Charakterwert (Regel 9). In der
# Referenz steht `baseDamage` als `STAT_RANGES.attackDamage.default`; hier hat die Def den Faktor 1
# (`base_damage_factor`), und der Basiswert kommt aus der `CharacterConfig`. Beide Tests laufen mit
# der echten Config und sind unabhängig davon, welchen Basiswert Daniel einstellt.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const CHARACTER_CONFIG_PATH: String = "res://src/config/character_config.tres"

var _config: DungeonAbilitiesConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as DungeonAbilitiesConfig


func _option(option_id: String) -> AbilityUpgradeOption:
	return _config.get_upgrade(option_id)


# --- Die zwei Tests der Referenz ---


func test_keeps_base_damage_linked_to_the_characters_attack_damage_baseline() -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig
	var baseline := character_config.attack_damage.default_value

	assert_eq(_config.fireball.base_damage_factor, 1.0)
	assert_eq(_config.fireball.get_base_damage(baseline), baseline)


func test_deals_exactly_attack_damage_total_damage_matching_the_boss_fireball_for_any_gear_level(
) -> void:
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig
	# Ein beliebiger Wert, wie ihn eine bestimmte Ausrüstungskombination liefern könnte.
	var character_stats := AbilityCharacterStats.create(
		37.0, 0.0, 2.0, 0.0, 0.0, character_config.attack_damage.default_value
	)

	var result := AbilityStats.compute(_config.fireball, character_stats, [])

	assert_almost_eq(result.damage_per_hit, 37.0, 0.000001)


# --- Config-Test (Regel 8) und Werte der Referenz ---


func test_all_dungeon_abilities_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DungeonAbilitiesConfig)

	assert_gt(
		all_configs.size(), 0, "Keine DungeonAbilitiesConfig-.tres unter %s" % CONFIG_DIRECTORY
	)
	for config in all_configs:
		assert_eq(
			(config as DungeonAbilitiesConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_fireball_has_the_values_of_the_reference() -> void:
	# DUNGEON_ABILITY_DEFS.fireball: "Feuerball", "Feuert automatisch auf den nächsten Gegner in
	# Reichweite.", icon "🔥", baseCooldownMs 500, baseRangePx 750, projectileSpeedPx 700.
	var fireball := _config.fireball

	assert_eq(fireball.display_name, "Feuerball")
	assert_eq(fireball.description, "Feuert automatisch auf den nächsten Gegner in Reichweite.")
	assert_eq(fireball.icon, "🔥")
	assert_eq(fireball.base_cooldown_ms, 500.0)
	assert_eq(fireball.base_range_px, 750.0)
	assert_eq(fireball.projectile_speed_px, 700.0)


func test_the_three_other_abilities_come_from_their_own_configs() -> void:
	assert_eq(_config.firewave.resource_path, CONFIG_DIRECTORY + "/firewave_config.tres")
	assert_eq(_config.flame_cloak.resource_path, CONFIG_DIRECTORY + "/flame_cloak_config.tres")
	assert_eq(_config.meteor_shower.resource_path, CONFIG_DIRECTORY + "/meteor_shower_config.tres")


func test_the_catalog_has_the_options_of_the_prd_and_the_kept_ones_with_unique_ids() -> void:
	var expected_ids: Array[String] = [
		"quick_cast",
		"glowing_power",
		"glowing_power_rare",
		"glowing_power_epic",
		"glowing_power_legendary",
		"wide_flames",
		"wide_flames_rare",
		"wide_flames_epic",
		"wide_flames_legendary",
		"swift_feet",
		"swift_feet_rare",
		"swift_feet_epic",
		"swift_feet_legendary",
		"sharp_eye",
		"sharp_eye_rare",
		"sharp_eye_epic",
		"sharp_eye_legendary",
		"deadly_force",
		"deadly_force_rare",
		"deadly_force_epic",
		"deadly_force_legendary",
		"fireball_base_damage_boost",
		"fire_wave",
		"flame_cloak",
		"unlock_meteor_shower",
		"ember_heart",
		"filler_heal",
		"filler_exp",
		"spark_souls",
		"phoenix_ash",
		"firestorm",
		"fireball_korona",
		"fireball_shard_rain",
		"fireball_wildfire",
		"chain_endless_spark",
		"chain_world_thunder",
		"chain_storm_wall",
		"pulse_avalanche",
		"pulse_black_hole",
		"pulse_polyphony",
		"lance_polar_wind",
		"lance_ice_prison",
		"lance_frost_cascade",
		"beam_spectrum",
		"beam_plasma_flame",
		"beam_fire_mill",
		"spirits_spark_sea",
		"spirits_titan",
		"spirits_wisp_brood",
		"mine_bombardment",
		"mine_glyph_ban",
		"mine_second_ignition",
		"meteor_worldbreaker",
		"meteor_starfall",
		"meteor_ember_crater",
		"firewave_shockwave",
		"firewave_echo",
		"firewave_heartbeat",
		"cloak_heat_up",
		"cloak_corpse_igniter",
		"cloak_ember_armor",
		"ember_quake",
		"world_blaze",
		"eternal_ember",
		# PRD Karten, Builds und Entwicklungen, Etappe A2: Werte-Karten Ebene 2 und 3, Mehr-Topf.
		"fire_power",
		"fire_power_rare",
		"fire_power_epic",
		"fire_power_legendary",
		"storm_power",
		"storm_power_rare",
		"storm_power_epic",
		"storm_power_legendary",
		"projectile_force",
		"projectile_force_rare",
		"projectile_force_epic",
		"projectile_force_legendary",
		"chain_strength",
		"chain_strength_rare",
		"chain_strength_epic",
		"chain_strength_legendary",
		"precise_projectiles",
		"precise_projectiles_rare",
		"precise_projectiles_epic",
		"precise_chains",
		"precise_chains_rare",
		"precise_chains_epic",
		"flight_wind",
		"flight_wind_rare",
		"flight_wind_epic",
		"second_call",
		"smolder",
		"execution",
		"voltage_spike",
		"opening_strike",
		"spark_igniter",
		"life_spark",
		"narrowing",
		"glass_power",
		"purity",
		"extra_shot",
		"pierce_shot",
		"bounce_shot",
		"keen_sense",
		"impact_splinters",
		"relay",
		"far_jump",
		"forking",
		"chain_force",
		"feedback",
		"second_layer",
		"retaliation",
		"thick_air",
		"quake_echo",
		"whirl_pull",
		"long_burn",
		"flying_fire",
		"ash_explosion",
		"high_current",
		"short_circuit",
		"current_flow",
		"fireball_twin_shot",
		"fireball_heat_core",
		"fireball_swift_fire",
		"chain_full_charge",
		"chain_branch",
		"chain_spark_arc",
		"chain_lightning_path",
		"fireball_fire_ring",
		"fireball_solar_system",
		"fireball_salvo",
		"fireball_drum_fire",
		"fireball_sky_fire",
		"fireball_fire_rain",
		"chain_ball_lightning",
		"chain_plasma_balls",
		"chain_steady_discharge",
		"chain_thunderstorm",
		"chain_conductor",
		"chain_cascade",
		"fireball_ember_ring",
		"chain_thunder_crown",
		"plasma",
		"glowing_wire",
		"burning_storm",
		"pulse_force",
		"pulse_width",
		"pulse_beat",
		"pulse_glow",
		"lance_ice_tip",
		"lance_twin_lance",
		"lance_cold_breath",
		"lance_ice_drill",
		"beam_heat",
		"beam_far_beam",
		"beam_preglow",
		"beam_glow",
		"spirits_ember_bite",
		"spirits_spirit_call",
		"spirits_hunting_drive",
		"spirits_ember_life",
		"mine_blast_force",
		"mine_rune_supply",
		"mine_arming",
		"mine_blast_radius",
		"lance_ice_mirror",
		"lance_mirror_hall",
		"lance_cold_store",
		"lance_lance_wall",
		"lance_ice_rain",
		"lance_blizzard",
		"pulse_stone",
		"pulse_stone_circle",
		"pulse_step_pulse",
		"pulse_march_beat",
		"pulse_far_pulse",
		"pulse_pulse_rain",
		"mine_rune_golem",
		"mine_pioneer_squad",
		"mine_carpet",
		"mine_belt",
		"mine_corpse_rune",
		"mine_chain_field",
		"beam_glow_tower",
		"beam_tower_chain",
		"beam_heat_bursts",
		"beam_lasting_glow",
		"beam_glow_pillar",
		"beam_pillar_field",
		"spirits_hort",
		"spirits_castle",
		"spirits_charge",
		"spirits_storm",
		"spirits_bond",
		"spirits_chains",
		"heat_buildup",
		"wide_beam",
		"beam_split",
		"reinforcement",
		"element_heir",
		"ember_fall",
		"trap_supply",
		"spark_gap",
		"mine_layer",
		"aura_glow",
		"aura_glow_rare",
		"aura_glow_epic",
		"aura_glow_legendary",
		"spirit_force",
		"spirit_force_rare",
		"spirit_force_epic",
		"spirit_force_legendary",
		"trap_lore",
		"trap_lore_rare",
		"trap_lore_epic",
		"trap_lore_legendary",
		"beam_force",
		"beam_force_rare",
		"beam_force_epic",
		"beam_force_legendary",
		"precise_traps",
		"precise_traps_rare",
		"precise_traps_epic",
		"glow_focus",
		"glow_focus_rare",
		"glow_focus_epic",
		"clockwork",
		"clockwork_rare",
		"clockwork_epic",
		"endurance",
		"endurance_rare",
		"endurance_epic",
		"biting_cold",
		"deep_sleep",
		"shatter_death",
		"frostbite",
		"brittle_break",
		"frost_power",
		"frost_power_rare",
		"frost_power_epic",
		"frost_power_legendary",
		"thermal_shock",
		"superconductor",
		"cold_ember",
		"thaw",
		"frost_spark",
		"icy_fire",
		"pulse_shock_front",
		"lance_thorn_cloak",
		"beam_sun_corona",
		"spirits_fire_drakes",
		"mine_wave",
	]
	var found_ids: Array[String] = []
	for option in _config.upgrades:
		found_ids.append(option.id)

	assert_eq(found_ids, expected_ids)


func test_the_normal_upgrades_have_the_values_of_the_prd() -> void:
	# [id, Name, max. Stufen, Seltenheit, Geltung]
	var expected: Array = [
		["quick_cast", "Schnellzauber", 5, AbilityUpgradeOption.Scope.ANY],
		["glowing_power", "Glühende Macht", 0, AbilityUpgradeOption.Scope.ANY],
		["wide_flames", "Weite Flammen", 0, AbilityUpgradeOption.Scope.ANY],
	]
	for entry: Array in expected:
		var option := _option(entry[0])
		assert_eq(option.label, entry[1], entry[0])
		assert_eq(option.max_picks_per_run, entry[2], entry[0])
		assert_eq(option.scope, entry[3], entry[0])
		assert_eq(option.rarity, UpgradeRarity.Rarity.COMMON, entry[0])

	assert_eq((_option("quick_cast").effect as CooldownReductionEffect).percent, 10.0)
	assert_eq((_option("glowing_power").effect as DamageBonusEffect).percent, 2.0)
	assert_eq((_option("wide_flames").effect as AreaBonusEffect).percent, 2.0)


func test_damage_area_and_speed_come_in_four_rarities_without_a_pick_limit() -> void:
	var expected_percents: Array[float] = [2.0, 5.0, 9.0, 20.0]
	var expected_rarities: Array[UpgradeRarity.Rarity] = UpgradeRarity.ORDER
	for family: String in ["glowing_power", "wide_flames", "swift_feet"]:
		for tier_index in 4:
			var suffix := ["", "_rare", "_epic", "_legendary"][tier_index] as String
			var option := _option(family + suffix)
			assert_eq(option.rarity, expected_rarities[tier_index], option.id)
			assert_eq(option.max_picks_per_run, 0, "kein Limit: %s" % option.id)
			assert_eq(option.scope, AbilityUpgradeOption.Scope.ANY, option.id)
			assert_eq(option.effect.get("percent"), expected_percents[tier_index], option.id)
	assert_true(_option("swift_feet").effect is MoveSpeedBonusEffect)


func test_the_crit_cards_have_four_rarities_with_the_agreed_values() -> void:
	var families: Dictionary[String, Array] = {
		"sharp_eye": [3.0, 5.0, 8.0, 15.0],
		"deadly_force": [10.0, 15.0, 25.0, 40.0],
	}
	var rarities: Array[UpgradeRarity.Rarity] = [
		UpgradeRarity.Rarity.COMMON,
		UpgradeRarity.Rarity.RARE,
		UpgradeRarity.Rarity.EPIC,
		UpgradeRarity.Rarity.LEGENDARY
	]
	for family in families:
		for tier_index in 4:
			var suffix := ["", "_rare", "_epic", "_legendary"][tier_index] as String
			var option := _option(family + suffix)
			assert_eq(option.rarity, rarities[tier_index], option.id)
			assert_eq(option.stat_family, family, option.id)
			assert_eq(option.scope, AbilityUpgradeOption.Scope.ANY, option.id)
			assert_eq(option.effect.get("percent"), families[family][tier_index], option.id)
	assert_true(_option("sharp_eye").effect is CritChanceBonusEffect)
	assert_true(_option("deadly_force").effect is CritDamageBonusEffect)


func test_wide_flames_wait_for_an_area_or_an_aura() -> void:
	var wide_flames := _option("wide_flames")

	assert_eq(wide_flames.required_tags, AbilityTag.Tag.AREA | AbilityTag.Tag.AURA)


func test_the_three_cards_that_became_runes_are_gone() -> void:
	# PRD Stäbe/Runen/Passivbaum 5.3: Mehrfachschuss, Durchschlag und Feuerring sind jetzt
	# Unterstützungs-Runen (Mehrfachgeschoss, Durchbohren, Feuerring) und keine Karten mehr.
	for former_id: String in ["multi_shot", "fireball_piercing", "fireball_directional_ring"]:
		assert_null(_config.get_upgrade(former_id), former_id)
	var runes := load("res://src/config/runes/rune_catalog.tres") as RuneCatalog
	for rune_id: StringName in [&"multi_projectile", &"pierce", &"fire_ring"]:
		assert_not_null(runes.get_support_rune(rune_id), rune_id)


func test_the_kept_fireball_options_have_their_old_values_and_are_rare_where_planned() -> void:
	# [id, Name, max. Stufen, Seltenheit]
	var expected: Array = [
		["fireball_base_damage_boost", "Großes Kaliber", 3, UpgradeRarity.Rarity.COMMON],
	]
	for entry: Array in expected:
		var option := _option(entry[0])
		assert_eq(option.label, entry[1], entry[0])
		assert_eq(option.max_picks_per_run, entry[2], entry[0])
		assert_eq(option.rarity, entry[3], entry[0])
		# PRD Karten, Builds und Entwicklungen 9.2: Zauberkarte des Feuerballs (vorher für jeden
		# Start-Zauber „Grundschaden erhöhen“, +0,5 Grundschaden).
		assert_eq(option.scope, AbilityUpgradeOption.Scope.FIREBALL, entry[0])

	assert_eq((_option("fireball_base_damage_boost").effect as DamageBonusEffect).percent, 12.0)
	# Aufsammelradius und Explosionsradius sind keine Level-up-Upgrades mehr (Daniel, 20.11.2026):
	# der Magnet und der Schlüsselknoten Glutbersten im Passivbaum übernehmen.
	assert_null(_config.get_upgrade("magnetism"))
	assert_null(_config.get_upgrade("fireball_explosion"))


func test_the_cloak_and_the_wave_have_five_stages_that_belong_to_their_ability() -> void:
	var cloak := _option("flame_cloak")
	var wave := _option("fire_wave")

	assert_eq(cloak.scope, AbilityUpgradeOption.Scope.FLAME_CLOAK)
	assert_eq(wave.scope, AbilityUpgradeOption.Scope.FIREWAVE)
	for option: AbilityUpgradeOption in [cloak, wave]:
		assert_eq(option.max_picks_per_run, 5, option.id)
		assert_eq(option.rarity, UpgradeRarity.Rarity.COMMON, option.id)
		assert_true(option.get_effect_for_stack(1) is UnlockAbilityEffect, option.id)
		assert_eq(option.later_stack_effects.size(), 4, option.id)
	assert_true(cloak.effect.unlocks(DungeonAbility.Id.FLAME_CLOAK))
	assert_true(wave.effect.unlocks(DungeonAbility.Id.FIREWAVE))


func test_the_cloak_stages_follow_the_prd() -> void:
	var cloak := _option("flame_cloak")

	assert_eq((cloak.get_effect_for_stack(2) as FlameCloakRadiusBoostEffect).percent, 20.0)
	assert_eq((cloak.get_effect_for_stack(3) as DamageBonusEffect).percent, 30.0)
	assert_eq((cloak.get_effect_for_stack(4) as CooldownReductionEffect).percent, 20.0)
	assert_eq((cloak.get_effect_for_stack(5) as FlameCloakVulnerabilityEffect).percent, 10.0)


func test_the_wave_stages_follow_the_prd() -> void:
	var wave := _option("fire_wave")

	assert_eq((wave.get_effect_for_stack(2) as DamageBonusEffect).percent, 25.0)
	assert_eq((wave.get_effect_for_stack(3) as CooldownReductionEffect).percent, 15.0)
	assert_eq((wave.get_effect_for_stack(4) as AreaBonusEffect).percent, 25.0)
	assert_eq((wave.get_effect_for_stack(5) as FirewaveSecondWaveEffect).delay_ms, 400.0)


func test_the_meteor_shower_has_five_stages_that_belong_to_it() -> void:
	# PRD Fähigkeiten-Wandlung 3.4: eine Karte mit 5 Stufen statt Freischalten plus drei Boni.
	var meteor := _option("unlock_meteor_shower")

	assert_eq(meteor.label, "Meteorschauer")
	assert_eq(meteor.scope, AbilityUpgradeOption.Scope.METEOR_SHOWER)
	assert_eq(meteor.max_picks_per_run, 5)
	assert_eq(meteor.rarity, UpgradeRarity.Rarity.COMMON)
	assert_true(meteor.effect.unlocks(DungeonAbility.Id.METEOR_SHOWER))
	assert_eq(meteor.later_stack_effects.size(), 4)
	for stage in range(2, 6):
		assert_true(meteor.get_effect_for_stack(stage) is CombinedUpgradeEffect, "Stufe %d" % stage)
	for removed_id: String in [
		"meteor_shower_extra_meteors", "meteor_shower_radius_boost", "meteor_shower_damage_boost"
	]:
		assert_null(_config.get_upgrade(removed_id), removed_id)


func test_the_meteor_shower_reaches_8_meteors_and_80_percent_radius_and_damage_on_stage_5() -> void:
	# Daniel (22.11.2026): bis Stufe 5 8 Meteore, +80 % AOE-Radius, +80 % Schaden. Nachgerechnet
	# aus der Config: 2 Meteore zu Beginn, Radius 120, Schaden 1,5 mal der Basiswert.
	var character_config := load(CHARACTER_CONFIG_PATH) as CharacterConfig
	var baseline := character_config.attack_damage.default_value
	var character_stats := AbilityCharacterStats.create(baseline, 0.0, 2.0, 0.0, 0.0, baseline)
	var meteor_config := _config.meteor_shower
	var stage_effects := _option("unlock_meteor_shower").get_effects_up_to_stack(5)

	var stats := MeteorShowerStats.compute(meteor_config, character_stats, stage_effects)

	assert_eq(stats.strikes_per_spawn, 8)
	assert_almost_eq(stats.radius_px, meteor_config.radius_px * 1.8, 0.0001)
	assert_almost_eq(
		stats.damage_per_strike, meteor_config.base_damage_factor * baseline * 1.8, 0.0001
	)


func test_the_cooldown_option_applies_to_every_ability() -> void:
	var option := _option("quick_cast")

	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_true(option.applies_to(ability_id))
