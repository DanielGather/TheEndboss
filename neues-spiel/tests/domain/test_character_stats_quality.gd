extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 4, Etappe 4): Die Qualität ist ein eigener Faktor je
# Instanz: Basiswert x Qualität x (1 + Upgrade-%) x Rahmenfaktor. Erwartet aus Config und PRD (von
# Hand): Der Warlock-Ring "ring-1" würfelt den Grundwert Krit-Chance T5 mit Wurf 0: 0,016 x 1,5 =
# 0,024 (gear_affix_config.tres); der Ring "ring-2" den Grundwert Angriffsschaden T6 (0,02 x 1,5 =
# 0,03) und den Affix Krit-Chance T5 (0,016). Qualität Gut +5 %, Erlesen +10 %, Meisterwerk +20 %,
# Kunstwerk +30 %; Upgrade-Stufe 1 des Warlock-Rings +5 %; Fassung vom Typ Präzision (Krit-Chance)
# mit belegtem Bonusfeld +35 % (25 % Typ, 10 % volle Fläche, PRD_Rahmen_Umrandung). Meisterwerk im
# vollen Rahmen = 2,4 % x 1,2 x 1,35 = 3,888 %.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.000001
const TIER := ItemQuality.Tier
const PRECISION: Dictionary[String, String] = {"frame-1": "praezision"}

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _ring_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(&"crit_chance", 5, 0.0)


func _gear() -> GearAffixStore:
	return GearAffixStore.create_empty().with_piece("ring-1", _ring_values()).with_piece(
		"ring-2",
		SaveFixture.rolled_piece(
			&"attack_damage", 6, 0.0, [SaveFixture.rolled(&"crit_chance", 5, 0.0)]
		)
	)


func _final_stats(
	active_grid: Array[GridItemEntry],
	qualities: Dictionary[String, int] = {},
	upgrades: Dictionary[String, int] = {}
) -> FinalStats:
	return CharacterStats.compute_final_stats(
		active_grid, upgrades, _game_content, qualities, null, null, PRECISION, {}, 0, null, _gear()
	)


func _base_crit_chance() -> float:
	return CharacterStats.compute_final_stats([], {}, _game_content).crit_chance.total


func _crit_chance_with(
	active_grid: Array[GridItemEntry],
	qualities: Dictionary[String, int],
	upgrades: Dictionary[String, int] = {}
) -> float:
	return _final_stats(active_grid, qualities, upgrades).crit_chance.total


func _ring_in_the_grid() -> Array[GridItemEntry]:
	return [GridFixture.entry("ring-1", "warlock_ring", 0, 0)]


func _ring_in_a_setting_frame() -> Array[GridItemEntry]:
	return [
		GridFixture.entry("frame-1", "copper_setting_frame", 0, 0),
		GridFixture.entry("ring-1", "warlock_ring", 1, 1),
	]


func test_each_tier_scales_all_values_of_the_ring() -> void:
	var expected_factors: Dictionary[ItemQuality.Tier, float] = {
		TIER.NORMAL: 1.0,
		TIER.GOOD: 1.05,
		TIER.FINE: 1.10,
		TIER.MASTERWORK: 1.20,
		TIER.ARTWORK: 1.30
	}
	for tier in expected_factors:
		var crit_chance := _crit_chance_with(_ring_in_the_grid(), {"ring-1": tier})

		assert_almost_eq(
			crit_chance,
			_base_crit_chance() + 0.024 * expected_factors[tier],
			CLOSE_ENOUGH,
			ItemQuality.get_key_name(tier)
		)


func test_an_instance_without_a_quality_entry_is_normal() -> void:
	var crit_chance := _crit_chance_with(_ring_in_the_grid(), {})

	assert_almost_eq(crit_chance, _base_crit_chance() + 0.024, CLOSE_ENOUGH)


func test_the_quality_of_another_instance_does_not_count() -> void:
	var crit_chance := _crit_chance_with(_ring_in_the_grid(), {"ring-99": TIER.ARTWORK})

	assert_almost_eq(crit_chance, _base_crit_chance() + 0.024, CLOSE_ENOUGH)


func test_the_quality_scales_every_value_of_a_ring() -> void:
	var grid: Array[GridItemEntry] = [GridFixture.entry("ring-2", "gear_ring", 0, 0)]

	var final_stats := _final_stats(grid, {"ring-2": TIER.MASTERWORK})

	var base_stats := _final_stats([])
	assert_almost_eq(
		final_stats.attack_damage.total, base_stats.attack_damage.total + 0.03 * 1.2, CLOSE_ENOUGH
	)
	assert_almost_eq(
		final_stats.crit_chance.total, base_stats.crit_chance.total + 0.016 * 1.2, CLOSE_ENOUGH
	)


func test_a_masterwork_ring_in_a_full_frame_gives_3_888_percent() -> void:
	var crit_chance := _crit_chance_with(_ring_in_a_setting_frame(), {"ring-1": TIER.MASTERWORK})

	assert_almost_eq(crit_chance, _base_crit_chance() + 0.03888, CLOSE_ENOUGH)


func test_quality_upgrade_and_frame_are_multiplied() -> void:
	var crit_chance := _crit_chance_with(
		_ring_in_a_setting_frame(), {"ring-1": TIER.MASTERWORK}, {"ring-1": 1}
	)

	# 0,024 x 1,2 (Meisterwerk) x 1,05 (Upgrade-Stufe 1) x 1,35 (voller Rahmen) = 0,040824.
	assert_almost_eq(crit_chance, _base_crit_chance() + 0.040824, CLOSE_ENOUGH)


func test_the_frame_part_of_the_breakdown_includes_the_quality() -> void:
	var final_stats := _final_stats(_ring_in_a_setting_frame(), {"ring-1": TIER.MASTERWORK})

	# Ausrüstung 0,024 x 1,2 x 1,35 = 0,03888, davon der Rahmen 0,024 x 1,2 x 0,35 = 0,01008.
	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.03888, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.crit_chance.frame_bonus, 0.01008, CLOSE_ENOUGH)


func test_the_tooltip_values_equal_the_contribution_to_the_final_stats() -> void:
	var frame_bonus := StatBlock.with_values({Stats.StatKey.CRIT_CHANCE: 0.35})
	var tooltip_stats := CharacterStats.compute_item_stats(
		"warlock_ring", 1, _game_content, frame_bonus, 1.2, null, _ring_values()
	)

	var final_contribution := (
		_crit_chance_with(_ring_in_a_setting_frame(), {"ring-1": TIER.MASTERWORK}, {"ring-1": 1})
		- _base_crit_chance()
	)
	assert_almost_eq(tooltip_stats.crit_chance, 0.040824, CLOSE_ENOUGH)
	assert_almost_eq(tooltip_stats.crit_chance, final_contribution, CLOSE_ENOUGH)


func test_the_item_values_default_to_the_normal_quality() -> void:
	var tooltip_stats := CharacterStats.compute_item_stats(
		"warlock_ring", 0, _game_content, null, 1.0, null, _ring_values()
	)

	assert_almost_eq(tooltip_stats.crit_chance, 0.024, CLOSE_ENOUGH)


func test_the_factor_of_a_tier_comes_from_the_config() -> void:
	var config := _game_content.quality_config

	assert_almost_eq(config.get_stat_factor(TIER.NORMAL), 1.0, CLOSE_ENOUGH)
	assert_almost_eq(config.get_stat_factor(TIER.GOOD), 1.05, CLOSE_ENOUGH)
	assert_almost_eq(config.get_stat_factor(TIER.ARTWORK), 1.30, CLOSE_ENOUGH)


func test_a_missing_tier_definition_means_no_bonus() -> void:
	assert_eq(QualityConfig.new().get_stat_factor(TIER.MASTERWORK), 1.0)


func test_the_tier_of_an_instance_is_normal_without_an_entry() -> void:
	var qualities: Dictionary[String, int] = {"a": TIER.FINE}

	assert_eq(ItemQuality.get_tier(qualities, "a"), TIER.FINE)
	assert_eq(ItemQuality.get_tier(qualities, "b"), TIER.NORMAL)


func test_the_final_stats_of_the_game_state_include_the_quality() -> void:
	var game_state: Node = autofree(preload("res://src/autoloads/game_state.gd").new())
	var save_service: Node = autofree(preload("res://src/autoloads/save_service.gd").new())
	var repository := FakeSaveRepository.new()
	save_service.setup(repository)
	game_state.setup(_game_content, save_service)
	var qualities: Dictionary[String, int] = {"ring-1": TIER.MASTERWORK}
	var save_data := SaveFixture.with_affixes(
		SaveData.create_new(_game_content).with_active_grid(_ring_in_the_grid()),
		"ring-1",
		_ring_values()
	)
	repository.load_outcome = LoadedSave.create(
		save_data.with_quality_data(qualities, {} as Dictionary[String, String], {})
	)
	game_state.load_game()

	var final_stats: FinalStats = game_state.get_final_stats()

	# 0,024 x 1,2 (Meisterwerk) = 0,0288.
	assert_almost_eq(final_stats.crit_chance.total, _base_crit_chance() + 0.0288, CLOSE_ENOUGH)
