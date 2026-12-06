extends GutTest

# Portiert aus computeStats.test.ts (TheIdle). `toBeCloseTo` wird zu assert_almost_eq.

const CHARACTER_CONFIG_PATH: String = "res://src/config/character_config.tres"
const CLOSE_ENOUGH: float = 0.0001

var _character_config: CharacterConfig


func before_all() -> void:
	_character_config = load(CHARACTER_CONFIG_PATH) as CharacterConfig


## Basiswerte aus der Config, nur Leben überschrieben.
func _base_stats_with_max_hp(max_hp: float) -> StatBlock:
	var base_stats := StatCalculator.create_base_stats(_character_config)
	base_stats.max_hp = max_hp
	return base_stats


## Instanzen der Items ohne Qualität und Rahmen.
func _plain(item_ids: Array[String]) -> Array[ActiveItem]:
	var active_items: Array[ActiveItem] = []
	for item_id in item_ids:
		active_items.append(ActiveItem.create(item_id))
	return active_items


func _compute(
	base_stats: StatBlock,
	active_items: Array[ActiveItem],
	equipment_stats: Dictionary[String, StatBlock]
) -> FinalStats:
	return StatCalculator.compute_stats(
		base_stats, active_items, equipment_stats, _character_config
	)


func _assert_breakdown(
	breakdown: StatBreakdown,
	expected_base: float,
	expected_flat_bonus: float,
	expected_percent_bonus: float,
	expected_total: float
) -> void:
	assert_eq(breakdown.base, expected_base, "base")
	assert_eq(breakdown.flat_bonus, expected_flat_bonus, "flat_bonus")
	assert_eq(breakdown.percent_bonus, expected_percent_bonus, "percent_bonus")
	assert_eq(breakdown.total, expected_total, "total")


func _copper_helmet_stats(max_hp: float) -> Dictionary[String, StatBlock]:
	return {"copper_helmet": StatBlock.with_values({Stats.StatKey.MAX_HP: max_hp})}


# --- computeStats ---------------------------------------------------------------------------


func test_returns_the_base_value_unchanged_when_nothing_is_equipped() -> void:
	var result := _compute(_base_stats_with_max_hp(100.0), _plain([]), {})

	_assert_breakdown(result.max_hp, 100.0, 0.0, 0.0, 100.0)


func test_adds_a_flat_bonus_from_an_equipped_item() -> void:
	var result := _compute(
		_base_stats_with_max_hp(100.0), _plain(["copper_helmet"]), _copper_helmet_stats(20.0)
	)

	_assert_breakdown(result.max_hp, 100.0, 20.0, 0.0, 120.0)


func test_sums_flat_bonuses_from_multiple_equipped_items() -> void:
	var equipment_stats: Dictionary[String, StatBlock] = {
		"copper_helmet": StatBlock.with_values({Stats.StatKey.MAX_HP: 20.0}),
		"swift_boots": StatBlock.with_values({Stats.StatKey.MAX_HP: 10.0}),
	}

	var result := _compute(
		_base_stats_with_max_hp(100.0), _plain(["copper_helmet", "swift_boots"]), equipment_stats
	)

	_assert_breakdown(result.max_hp, 100.0, 30.0, 0.0, 130.0)


func test_counts_every_instance_of_the_same_item_separately() -> void:
	var result := _compute(
		_base_stats_with_max_hp(100.0),
		_plain(["copper_helmet", "copper_helmet"]),
		_copper_helmet_stats(20.0)
	)

	_assert_breakdown(result.max_hp, 100.0, 40.0, 0.0, 140.0)


func test_ignores_item_ids_without_a_definition() -> void:
	var result := _compute(_base_stats_with_max_hp(100.0), _plain(["ghost_item"]), {})

	assert_eq(result.max_hp.total, 100.0)


func test_only_affects_the_stats_explicitly_set_on_the_item_all_other_stats_stay_untouched(
) -> void:
	var result := _compute(
		_base_stats_with_max_hp(100.0), _plain(["copper_helmet"]), _copper_helmet_stats(20.0)
	)

	assert_eq(result.attack_damage.flat_bonus, 0.0)
	assert_eq(result.crit_chance.flat_bonus, 0.0)


func test_clamps_the_result_to_the_stat_definitions_cap() -> void:
	var equipment_stats: Dictionary[String, StatBlock] = {
		"haste_gloves": StatBlock.with_values({Stats.StatKey.CRIT_CHANCE: 5.0})
	}

	var result := _compute(
		_base_stats_with_max_hp(100.0), _plain(["haste_gloves"]), equipment_stats
	)

	assert_eq(result.crit_chance.total, _character_config.crit_chance.max_value)


func test_clamps_the_result_to_the_stat_definitions_floor() -> void:
	var equipment_stats: Dictionary[String, StatBlock] = {
		"cursed_ring": StatBlock.with_values({Stats.StatKey.ATTACK_DAMAGE: -1000.0})
	}

	var result := _compute(_base_stats_with_max_hp(100.0), _plain(["cursed_ring"]), equipment_stats)

	assert_eq(result.attack_damage.total, _character_config.attack_damage.min_value)


# --- computeStats with a quality factor per item (früher: upgraded items) --------------------


func _helmet_stats() -> Dictionary[String, StatBlock]:
	return {
		"copper_helmet":
		StatBlock.with_values({Stats.StatKey.MAX_HP: 20.0, Stats.StatKey.ATTACK_DAMAGE: 10.0})
	}


func test_scales_every_stat_of_an_item_by_its_quality_factor() -> void:
	# Faktor 1,15: 20 * 1,15 = 23 Leben, 10 * 1,15 = 11,5 Angriffsschaden.
	var active_items: Array[ActiveItem] = [ActiveItem.create("copper_helmet", null, 1.15)]

	var result := _compute(_base_stats_with_max_hp(100.0), active_items, _helmet_stats())

	assert_almost_eq(result.max_hp.flat_bonus, 23.0, CLOSE_ENOUGH)
	assert_almost_eq(result.attack_damage.flat_bonus, 11.5, CLOSE_ENOUGH)


func test_scales_each_instance_on_its_own_a_plain_copy_keeps_its_base_values() -> void:
	# Faktor 1,5 und 1,0: 20 * 1,5 + 20 = 50 Leben.
	var active_items: Array[ActiveItem] = [
		ActiveItem.create("copper_helmet", null, 1.5), ActiveItem.create("copper_helmet")
	]

	var result := _compute(_base_stats_with_max_hp(100.0), active_items, _helmet_stats())

	assert_almost_eq(result.max_hp.flat_bonus, 30.0 + 20.0, CLOSE_ENOUGH)


func test_does_not_change_stats_a_plain_item_has_at_0() -> void:
	var active_items: Array[ActiveItem] = [ActiveItem.create("copper_helmet", null, 1.3)]

	var result := _compute(_base_stats_with_max_hp(100.0), active_items, _helmet_stats())

	assert_eq(result.crit_chance.flat_bonus, 0.0)


# --- Godot-spezifisch: alle acht Werte und Unveränderlichkeit der Eingaben -------------------


func test_every_stat_gets_its_own_bonus_and_clamped_total() -> void:
	var bonus_per_stat: Dictionary[Stats.StatKey, float] = {
		Stats.StatKey.MAX_HP: 1.0,
		Stats.StatKey.HP_REGEN: 2.0,
		Stats.StatKey.ATTACK_DAMAGE: 3.0,
		Stats.StatKey.MOVE_SPEED: 4.0,
		Stats.StatKey.CRIT_CHANCE: 0.01,
		Stats.StatKey.CRIT_DAMAGE: 0.1,
		Stats.StatKey.LIFESTEAL: 0.02,
		Stats.StatKey.COOLDOWN_REDUCTION: 0.03,
	}
	var equipment_stats: Dictionary[String, StatBlock] = {
		"all_stats_item": StatBlock.with_values(bonus_per_stat)
	}

	var result := _compute(
		StatCalculator.create_base_stats(_character_config),
		_plain(["all_stats_item"]),
		equipment_stats
	)

	# Basiswerte aus STAT_RANGES: 100 / 0 / 1 / 400 / 0.05 / 2.0 / 0 / 0.
	assert_almost_eq(result.max_hp.total, 101.0, CLOSE_ENOUGH)
	assert_almost_eq(result.hp_regen.total, 2.0, CLOSE_ENOUGH)
	assert_almost_eq(result.attack_damage.total, 4.0, CLOSE_ENOUGH)
	assert_almost_eq(result.move_speed.total, 404.0, CLOSE_ENOUGH)
	assert_almost_eq(result.crit_chance.total, 0.06, CLOSE_ENOUGH)
	assert_almost_eq(result.crit_damage.total, 2.1, CLOSE_ENOUGH)
	assert_almost_eq(result.lifesteal.total, 0.02, CLOSE_ENOUGH)
	assert_almost_eq(result.cooldown_reduction.total, 0.03, CLOSE_ENOUGH)


func test_clamps_to_the_cap_of_each_stat_that_has_one() -> void:
	var bonus_per_stat: Dictionary[Stats.StatKey, float] = {
		Stats.StatKey.MOVE_SPEED: 10000.0,
		Stats.StatKey.CRIT_DAMAGE: 100.0,
		Stats.StatKey.LIFESTEAL: 10.0,
		Stats.StatKey.COOLDOWN_REDUCTION: 10.0,
	}
	var equipment_stats: Dictionary[String, StatBlock] = {
		"huge_bonus": StatBlock.with_values(bonus_per_stat)
	}

	var result := _compute(
		StatCalculator.create_base_stats(_character_config), _plain(["huge_bonus"]), equipment_stats
	)

	# Obergrenzen aus STAT_RANGES: 600 / 5 / 0.5 / 0.4. Der flache Bonus bleibt ungekürzt sichtbar.
	assert_eq(result.move_speed.total, 600.0)
	assert_eq(result.crit_damage.total, 5.0)
	assert_eq(result.lifesteal.total, 0.5)
	assert_eq(result.cooldown_reduction.total, 0.4)
	assert_eq(result.move_speed.flat_bonus, 10000.0)


func test_leaves_the_base_stats_unchanged() -> void:
	var base_stats := _base_stats_with_max_hp(100.0)

	_compute(base_stats, _plain(["copper_helmet"]), _copper_helmet_stats(20.0))

	assert_eq(base_stats.max_hp, 100.0)


# --- scaleItemStats -------------------------------------------------------------------------


func test_scale_returns_the_same_values_without_quality_and_frame() -> void:
	var stats := StatBlock.with_values({Stats.StatKey.MAX_HP: 10.0})

	var scaled := StatCalculator.scale_item_stats(stats)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(
			scaled.get_value(stat_key), stats.get_value(stat_key), Stats.get_key_name(stat_key)
		)


func test_scale_grows_every_stat_by_the_quality_factor_and_keeps_0_values_at_0() -> void:
	# Faktor 1,2: 10 * 1,2 = 12 Leben, 50 * 1,2 = 60 Tempo.
	var stats := StatBlock.with_values({Stats.StatKey.MAX_HP: 10.0, Stats.StatKey.MOVE_SPEED: 50.0})

	var scaled := StatCalculator.scale_item_stats(stats, null, 1.2)

	assert_almost_eq(scaled.max_hp, 12.0, CLOSE_ENOUGH)
	assert_almost_eq(scaled.move_speed, 60.0, CLOSE_ENOUGH)
	assert_eq(scaled.crit_chance, 0.0)


func test_scale_returns_a_new_block_and_leaves_the_original_untouched() -> void:
	var stats := StatBlock.with_values({Stats.StatKey.MAX_HP: 10.0})

	var scaled := StatCalculator.scale_item_stats(stats, null, 1.5)

	assert_ne(scaled, stats)
	assert_eq(stats.max_hp, 10.0)


# --- createBaseStats ------------------------------------------------------------------------


func test_base_stats_come_directly_from_the_config_so_a_config_change_applies_to_every_character(
) -> void:
	var base_stats := StatCalculator.create_base_stats(_character_config)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(
			base_stats.get_value(stat_key),
			_character_config.get_range(stat_key).default_value,
			Stats.get_key_name(stat_key)
		)


func test_base_stats_are_a_copy_and_changing_them_does_not_touch_the_config() -> void:
	var base_stats := StatCalculator.create_base_stats(_character_config)

	base_stats.max_hp = 999.0

	assert_eq(_character_config.max_hp.default_value, 100.0)
	assert_eq(StatCalculator.create_base_stats(_character_config).max_hp, 100.0)
