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


func test_there_are_fourteen_options_with_unique_ids_in_the_order_of_the_reference() -> void:
	var expected_ids: Array[String] = [
		"fireball_double_shot",
		"fireball_cooldown_reduction",
		"fireball_damage_boost",
		"fireball_base_damage_boost",
		"fireball_directional_ring",
		"fireball_piercing",
		"fireball_explosion",
		"unlock_firewave",
		"unlock_flame_cloak",
		"unlock_meteor_shower",
		"flame_cloak_radius_boost",
		"meteor_shower_extra_meteors",
		"meteor_shower_radius_boost",
		"meteor_shower_damage_boost",
	]
	var found_ids: Array[String] = []
	for option in _config.upgrades:
		found_ids.append(option.id)

	assert_eq(found_ids, expected_ids)


func test_the_fireball_options_have_the_labels_scope_and_limits_of_the_reference() -> void:
	# [id, label, maxPicksPerRun]; alle gelten für den Feuerball, außer "Schnellere Zauber": Das gilt
	# bewusst für alle Fähigkeiten (Abweichung von der Referenz, docs/migration/NOTES.md).
	var expected: Array = [
		["fireball_double_shot", "Doppelschuss", 1],
		["fireball_cooldown_reduction", "Schnellere Zauber", 0],
		["fireball_damage_boost", "Verstärkter Feuerball", 0],
		["fireball_base_damage_boost", "Grundschaden erhöhen", 2],
		["fireball_directional_ring", "Feuerring", 4],
		["fireball_piercing", "Durchschlag", 3],
		["fireball_explosion", "Explosionsradius", 1],
	]

	for entry: Array in expected:
		var option := _option(entry[0])
		assert_eq(option.label, entry[1], entry[0])
		var expected_scope := (
			AbilityUpgradeOption.Scope.ANY
			if entry[0] == "fireball_cooldown_reduction"
			else AbilityUpgradeOption.Scope.FIREBALL
		)
		assert_eq(option.scope, expected_scope, entry[0])
		assert_eq(option.max_picks_per_run, entry[2], entry[0])
		assert_false(option.has_requirement(), entry[0])


func test_the_fireball_effects_have_the_values_of_the_reference() -> void:
	var double_shot := _option("fireball_double_shot").effect as AdditionalProjectilesEffect
	assert_eq(double_shot.count, 2)
	assert_eq(double_shot.angle_offset_deg, 30.0)
	assert_eq(double_shot.damage_multiplier, 1.0)

	assert_eq(
		(_option("fireball_cooldown_reduction").effect as CooldownReductionEffect).percent, 5.0
	)
	assert_eq((_option("fireball_damage_boost").effect as DamageBonusEffect).percent, 5.0)
	assert_eq((_option("fireball_base_damage_boost").effect as FlatDamageBonusEffect).amount, 0.5)
	assert_eq((_option("fireball_piercing").effect as PiercingEffect).additional_hits, 1)

	var explosion := _option("fireball_explosion").effect as ExplosionOnImpactEffect
	assert_eq(explosion.radius_px, 80.0)
	assert_eq(explosion.damage_multiplier, 0.6)


func test_the_ring_has_the_four_tiers_of_the_reference() -> void:
	# [45, -45], [90, -90], [135, -135], [180]; die Zahl der Wahlen ist die Zahl der Stufen.
	var ring_option := _option("fireball_directional_ring")
	var ring := ring_option.effect as DirectionalRingEffect

	assert_eq(ring.tier_angles_deg.size(), 4)
	assert_eq(ring.tier_angles_deg[0], PackedFloat64Array([45.0, -45.0]))
	assert_eq(ring.tier_angles_deg[1], PackedFloat64Array([90.0, -90.0]))
	assert_eq(ring.tier_angles_deg[2], PackedFloat64Array([135.0, -135.0]))
	assert_eq(ring.tier_angles_deg[3], PackedFloat64Array([180.0]))
	assert_eq(ring.damage_multiplier, 1.0)
	assert_eq(ring_option.max_picks_per_run, ring.tier_angles_deg.size())


func test_the_unlock_options_name_the_abilities_they_unlock() -> void:
	var expected: Dictionary[String, DungeonAbility.Id] = {
		"unlock_firewave": DungeonAbility.Id.FIREWAVE,
		"unlock_flame_cloak": DungeonAbility.Id.FLAME_CLOAK,
		"unlock_meteor_shower": DungeonAbility.Id.METEOR_SHOWER,
	}

	for option_id in expected:
		var option := _option(option_id)
		assert_eq(option.scope, AbilityUpgradeOption.Scope.ANY, option_id)
		assert_eq(option.max_picks_per_run, 1, option_id)
		assert_false(option.has_requirement(), option_id)
		assert_true(option.effect.unlocks(expected[option_id]), option_id)


func test_the_boosts_of_the_unlocked_abilities_wait_for_their_unlock() -> void:
	# [id, label, effect-Wert, maxPicksPerRun, requiresUpgradeId]
	var cloak := _option("flame_cloak_radius_boost")
	assert_eq(cloak.label, "Flammenmantel: größerer Radius")
	assert_eq((cloak.effect as FlameCloakRadiusBoostEffect).percent, 15.0)
	assert_eq(cloak.max_picks_per_run, 0, "unbegrenzt wiederholbar")
	assert_eq(cloak.requires_upgrade_id, "unlock_flame_cloak")

	var swarm := _option("meteor_shower_extra_meteors")
	assert_eq(swarm.label, "Meteorschwarm")
	assert_eq((swarm.effect as MeteorShowerExtraStrikesEffect).count, 2)
	assert_eq(swarm.max_picks_per_run, 3)
	assert_eq(swarm.requires_upgrade_id, "unlock_meteor_shower")

	var radius := _option("meteor_shower_radius_boost")
	assert_eq(radius.label, "Meteorschauer: größerer Radius")
	assert_eq((radius.effect as MeteorShowerRadiusBoostEffect).percent, 20.0)
	assert_eq(radius.max_picks_per_run, 5)
	assert_eq(radius.requires_upgrade_id, "unlock_meteor_shower")

	var damage := _option("meteor_shower_damage_boost")
	assert_eq(damage.label, "Meteorschauer: mehr Schaden")
	assert_eq((damage.effect as MeteorShowerDamageBoostEffect).percent, 20.0)
	assert_eq(damage.max_picks_per_run, 5)
	assert_eq(damage.requires_upgrade_id, "unlock_meteor_shower")

	for option_id: String in [
		"flame_cloak_radius_boost",
		"meteor_shower_extra_meteors",
		"meteor_shower_radius_boost",
		"meteor_shower_damage_boost",
	]:
		assert_eq(_option(option_id).scope, AbilityUpgradeOption.Scope.ANY, option_id)


func test_the_cooldown_reduction_option_applies_to_every_ability() -> void:
	var option := _option("fireball_cooldown_reduction")

	assert_eq(option.scope, AbilityUpgradeOption.Scope.ANY)
	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_true(option.applies_to(ability_id))
