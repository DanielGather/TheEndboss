extends GutTest
## `GearAffixConfig`: alle Affixe der Ausrüstung und die Pools je Item-Art (PRD Item-Affixe 4.2 bis
## 4.4). Oben Ablehnungsfälle mit gebauten Instanzen, darunter die echten Werte der
## `gear_affix_config.tres`, von Hand aus dem PRD: Schablone T6 = 2–5, je Tier 2 höher, mal der
## Einheit des Affixes in der Einheit seines Trägers (Anteile bei Charakterwerten als Dezimalzahl).

const CONFIG_PATH: String = "res://src/config/gear/gear_affix_config.tres"
const SLOT = GridEquipmentItemDef.EquipmentSlot

## Einheit je Affix mit Tiers (PRD 4.4).
const UNITS: Dictionary[StringName, float] = {
	&"life": 3.0,
	&"barrier": 2.0,
	&"life_regen": 0.02,
	&"attack_damage": 0.01,
	&"move_speed": 4.0,
	&"crit_chance": 0.004,
	&"crit_damage": 0.015,
	&"lifesteal": 0.004,
	&"cooldown_reduction": 0.004,
	&"area_of_effect": 0.01,
	&"status_power": 0.015,
	&"fire_damage": 1.0,
	&"frost_damage": 1.0,
	&"lightning_damage": 1.0,
	&"projectile_damage": 1.0,
	&"area_damage": 1.0,
	&"companion_damage": 1.0,
	&"trap_damage": 1.0,
	&"elite_boss_damage": 1.0,
	&"normal_damage": 1.0,
	&"aura_tick_speed": 1.0,
	&"projectile_speed": 2.0,
}
const COUNT_AFFIXES: Array[StringName] = [&"extra_pierce", &"extra_chain_jump", &"extra_projectile"]

## Grundwerte je Item-Art (PRD 4.2).
const BASE_VALUES: Dictionary = {
	SLOT.HEAD: [&"life", &"barrier"],
	SLOT.CHEST: [&"life", &"barrier", &"life_regen"],
	SLOT.SHOULDERS: [&"life", &"life_regen"],
	SLOT.LEGS: [&"life", &"move_speed"],
	SLOT.HANDS: [&"attack_damage", &"crit_chance"],
	SLOT.FEET: [&"move_speed", &"cooldown_reduction"],
	SLOT.NECK: [&"crit_damage", &"lifesteal"],
	SLOT.RING: [&"crit_chance", &"attack_damage"],
}
## Affixe je Item-Art (PRD 4.3).
const POOLS: Dictionary = {
	SLOT.HEAD:
	[
		&"area_of_effect",
		&"status_power",
		&"fire_damage",
		&"frost_damage",
		&"lightning_damage",
		&"area_damage",
		&"cooldown_reduction",
		&"life_regen",
	],
	SLOT.CHEST:
	[&"life", &"barrier", &"life_regen", &"lifesteal", &"attack_damage", &"elite_boss_damage"],
	SLOT.SHOULDERS:
	[
		&"area_of_effect",
		&"barrier",
		&"attack_damage",
		&"companion_damage",
		&"trap_damage",
		&"aura_tick_speed",
	],
	SLOT.LEGS: [&"life_regen", &"barrier", &"lifesteal", &"cooldown_reduction", &"normal_damage"],
	SLOT.HANDS:
	[
		&"projectile_damage",
		&"projectile_speed",
		&"crit_damage",
		&"crit_chance",
		&"extra_pierce",
		&"extra_chain_jump",
		&"extra_projectile",
	],
	SLOT.FEET: [&"cooldown_reduction", &"life_regen", &"life", &"barrier", &"normal_damage"],
	SLOT.NECK:
	[
		&"fire_damage",
		&"frost_damage",
		&"lightning_damage",
		&"status_power",
		&"crit_damage",
		&"lifesteal",
		&"companion_damage",
		&"elite_boss_damage",
	],
	SLOT.RING:
	[
		&"fire_damage",
		&"frost_damage",
		&"lightning_damage",
		&"crit_chance",
		&"cooldown_reduction",
		&"area_of_effect",
		&"projectile_damage",
		&"area_damage",
	],
}

var config: GearAffixConfig


func before_all() -> void:
	config = load(CONFIG_PATH) as GearAffixConfig


func _stat(id: StringName, stat_key: Stats.StatKey) -> StatGearAffixDef:
	var affix := StatGearAffixDef.new()
	affix.id = id
	affix.display_name = String(id)
	affix.description = "+{w}"
	affix.stat_key = stat_key
	for tier in range(1, GearAffixDef.TIER_COUNT + 1):
		affix.tier_min_values.append(2.0 + 2.0 * (GearAffixDef.TIER_COUNT - tier))
		affix.tier_max_values.append(5.0 + 2.0 * (GearAffixDef.TIER_COUNT - tier))
	return affix


func _count(id: StringName) -> CountGearAffixDef:
	var affix := CountGearAffixDef.new()
	affix.id = id
	affix.display_name = String(id)
	affix.description = "+{w}"
	affix.description_plural = "+{w}"
	return affix


func _entry(id: StringName, weight: float = 1.0) -> GearAffixPoolEntry:
	var entry := GearAffixPoolEntry.new()
	entry.affix_id = id
	entry.weight = weight
	return entry


func _pool(
	slot: GridEquipmentItemDef.EquipmentSlot, base_ids: Array[StringName], ids: Array[StringName]
) -> GearAffixPoolDef:
	var pool := GearAffixPoolDef.new()
	pool.equipment_slot = slot
	for id in base_ids:
		pool.base_values.append(_entry(id))
	for id in ids:
		pool.affixes.append(_entry(id))
	return pool


## Vier Charakterwert-Affixe und ein Stückzahl-Affix, je Item-Art derselbe gültige Pool.
func _built_config() -> GearAffixConfig:
	var built := GearAffixConfig.new()
	built.affixes = [
		_stat(&"life", Stats.StatKey.MAX_HP),
		_stat(&"barrier", Stats.StatKey.BARRIER),
		_stat(&"regen", Stats.StatKey.HP_REGEN),
		_stat(&"crit", Stats.StatKey.CRIT_CHANCE),
		_count(&"pierce"),
	]
	for slot: GridEquipmentItemDef.EquipmentSlot in GearAffixConfig.GEAR_SLOTS:
		built.pools.append(_pool(slot, [&"life"], [&"barrier", &"regen", &"crit", &"pierce"]))
	return built


func test_a_built_config_with_a_pool_for_every_gear_slot_is_valid() -> void:
	assert_eq(_built_config().validate(), [] as Array[String])


func test_affixes_and_pools_are_found_by_id_and_slot() -> void:
	var built := _built_config()

	assert_eq(built.get_affix(&"barrier").id, &"barrier")
	assert_null(built.get_affix(&"unknown"))
	assert_eq(built.get_pool(SLOT.HANDS).equipment_slot, SLOT.HANDS)
	assert_null(built.get_pool(SLOT.WEAPON), "Stäbe haben keinen Pool")


func test_two_affixes_with_the_same_id_are_rejected() -> void:
	var built := _built_config()
	built.affixes.append(_stat(&"life", Stats.StatKey.MAX_HP))

	assert_has(built.validate(), 'Die Affix-ID "life" kommt mehrfach vor.')


func test_a_gear_slot_without_a_pool_is_rejected() -> void:
	var built := _built_config()
	built.pools.remove_at(0)

	assert_has(built.validate(), "Für die Item-Art HEAD fehlt ein Pool.")


func test_a_pool_entry_for_an_unknown_affix_is_rejected() -> void:
	var built := _built_config()
	built.pools[0].affixes.append(_entry(&"ghost"))

	assert_has(built.validate(), 'Pool HEAD: Den Affix "ghost" gibt es nicht.')


func test_a_base_value_must_be_a_character_stat() -> void:
	var built := _built_config()
	built.pools[0].base_values.append(_entry(&"pierce"))

	assert_has(built.validate(), 'Pool HEAD: Der Grundwert "pierce" ist kein Charakterwert.')


func test_a_pool_entry_needs_a_positive_weight() -> void:
	var built := _built_config()
	built.pools[0].affixes[0].weight = 0.0

	assert_has(
		built.validate(),
		"Pool HEAD: affixes[0]: weight muss endlich und größer als 0 sein (ist 0.0)."
	)


func test_a_pool_must_leave_two_affixes_beside_every_base_value() -> void:
	var built := _built_config()
	var no_counts: Array[StringName] = []

	# Ohne Stückzahl-Affixe bleiben barrier, regen und crit: genug.
	assert_eq(built.find_viability_problems(SLOT.HEAD, no_counts), [] as Array[String])

	built.pools[0] = _pool(SLOT.HEAD, [&"life", &"barrier"], [&"barrier", &"regen", &"pierce"])

	assert_has(
		built.find_viability_problems(SLOT.HEAD, no_counts),
		'Item-Art HEAD: Mit dem Grundwert "barrier" bleiben nur 1 Affixe (nötig sind 2).'
	)
	var with_pierce: Array[StringName] = [&"pierce"]
	assert_eq(built.find_viability_problems(SLOT.HEAD, with_pierce), [] as Array[String])


func test_the_factors_must_be_positive_and_the_weight_factor_at_most_one() -> void:
	var built := _built_config()
	built.base_value_factor = 0.0
	built.better_tier_weight_factor = 1.5

	var problems := built.validate()

	assert_has(problems, "base_value_factor muss endlich und größer als 0 sein (ist 0.0).")
	assert_has(problems, "better_tier_weight_factor muss zwischen 0.01 und 1.0 liegen (ist 1.5).")


# --- Die echte Config ---


func test_the_real_config_loads_and_is_valid() -> void:
	assert_not_null(config, "gear_affix_config.tres fehlt")
	if config == null:
		return
	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.base_value_factor, 1.5)
	assert_eq(config.better_tier_weight_factor, 0.5, "drei Tiers 4 : 2 : 1, zwei Tiers 2 : 1")


func test_there_are_twenty_two_tiered_affixes_and_three_count_affixes() -> void:
	var tiered: Array[StringName] = []
	var counts: Array[StringName] = []
	for affix in config.affixes:
		if affix.has_tiers():
			tiered.append(affix.id)
		else:
			counts.append(affix.id)

	assert_eq(tiered.size(), 22)
	for id: StringName in UNITS:
		assert_has(tiered, id)
	assert_eq(counts, COUNT_AFFIXES)


func test_every_tier_follows_the_template_two_to_five_times_the_unit() -> void:
	for id: StringName in UNITS:
		var affix := config.get_affix(id)
		var unit := UNITS[id]
		for tier in range(1, GearAffixDef.TIER_COUNT + 1):
			var steps_above_worst := GearAffixDef.TIER_COUNT - tier
			var tier_range := affix.get_tier_range(tier)
			assert_almost_eq(
				tier_range.x, unit * (2.0 + 2.0 * steps_above_worst), 0.00001, "%s T%d" % [id, tier]
			)
			assert_almost_eq(
				tier_range.y, unit * (5.0 + 2.0 * steps_above_worst), 0.00001, "%s T%d" % [id, tier]
			)


func test_some_ranges_as_the_player_reads_them() -> void:
	assert_eq(config.get_affix(&"life").get_tier_range(6), Vector2(6.0, 15.0))
	assert_eq(config.get_affix(&"life").get_tier_range(1), Vector2(36.0, 45.0))
	var crit := config.get_affix(&"crit_chance")
	assert_almost_eq(crit.get_tier_range(6).x, 0.008, 0.00001, "0,8 %")
	assert_almost_eq(crit.get_tier_range(1).y, 0.06, 0.00001, "6 %")
	assert_eq(config.get_affix(&"frost_damage").get_tier_range(6), Vector2(2.0, 5.0), "in Prozent")
	assert_eq(config.get_affix(&"projectile_speed").get_tier_range(1), Vector2(24.0, 30.0))


func test_the_carriers_are_what_the_prd_names() -> void:
	assert_eq((config.get_affix(&"barrier") as StatGearAffixDef).stat_key, Stats.StatKey.BARRIER)
	assert_eq(
		(config.get_affix(&"status_power") as StatGearAffixDef).stat_key, Stats.StatKey.STATUS_POWER
	)
	assert_eq(
		(config.get_affix(&"frost_damage") as TagDamageGearAffixDef).affected_tags,
		AbilityTag.Tag.FROST
	)
	assert_eq(
		(config.get_affix(&"area_damage") as TagDamageGearAffixDef).affected_tags,
		AbilityTag.Tag.AREA | AbilityTag.Tag.AURA
	)
	var elite_boss := config.get_affix(&"elite_boss_damage") as TargetDamageGearAffixDef
	assert_false(elite_boss.applies_to_normal)
	assert_true(elite_boss.applies_to_elite and elite_boss.applies_to_boss)
	var normal := config.get_affix(&"normal_damage") as TargetDamageGearAffixDef
	assert_true(normal.applies_to_normal and not normal.applies_to_elite)
	assert_eq(
		(config.get_affix(&"aura_tick_speed") as SpeedGearAffixDef).kind,
		SpeedGearAffixDef.Kind.AURA_TICK_SPEED
	)
	var projectile := config.get_affix(&"extra_projectile") as CountGearAffixDef
	assert_eq(projectile.kind, CountGearAffixDef.Kind.PROJECTILE)
	assert_eq(projectile.count, 1)
	assert_eq(projectile.extra_projectile_damage_percent, 50.0, "halber Schaden")


func test_every_gear_slot_has_the_base_values_and_the_pool_of_the_prd() -> void:
	for slot: GridEquipmentItemDef.EquipmentSlot in GearAffixConfig.GEAR_SLOTS:
		var pool := config.get_pool(slot)
		var slot_name: String = SLOT.keys()[slot]
		var base_ids: Array = []
		for entry in pool.base_values:
			base_ids.append(entry.affix_id)
		var affix_ids: Array = []
		for entry in pool.affixes:
			affix_ids.append(entry.affix_id)

		assert_eq(base_ids, BASE_VALUES[slot], "Grundwerte %s" % slot_name)
		assert_eq(affix_ids, POOLS[slot], "Pool %s" % slot_name)


func test_only_the_count_affixes_are_rare() -> void:
	for pool in config.pools:
		for entry in pool.affixes:
			var expected := 0.2 if COUNT_AFFIXES.has(entry.affix_id) else 1.0
			assert_eq(entry.weight, expected, String(entry.affix_id))


func test_a_starter_piece_needs_an_item_and_a_base_value() -> void:
	var starter := GearStarterPieceDef.new()

	assert_has(starter.validate(), "item_id darf nicht leer sein.")
	assert_has(starter.validate(), "base_affix_id darf nicht leer sein.")


func test_a_new_character_is_owed_gloves_with_damage_and_a_chest_with_life() -> void:
	# Daniel am 06.12.2026: Die ersten Gegner garantieren zwei einfache Teile.
	var starters := (load(CONFIG_PATH) as GearAffixConfig).starter_pieces

	assert_eq(starters.size(), 2)
	assert_eq(starters[0].item_id, "gear_hands")
	assert_eq(starters[0].base_affix_id, &"attack_damage")
	assert_eq(starters[1].item_id, "gear_chest")
	assert_eq(starters[1].base_affix_id, &"life")
