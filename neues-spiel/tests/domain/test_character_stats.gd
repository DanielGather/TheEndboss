extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle liest `characterStore.ts` (React-Selector) das aktive Raster
# und die Upgrade-Stufen aus dem Store und ruft `computeStats`. Hier ist das
# `CharacterStats.compute_final_stats`, eine reine Funktion über das aktive Raster, die Stufen und
# den Inhalt; `GameState.get_final_stats()` ruft sie mit seinem Spielstand auf (Regel 9: alle
# Charakterwerte kommen aus den Endwerten). Dass das Lager nicht zählt, prüft test_game_state.gd.
#
# Nur Ausrüstung im AKTIVEN Raster zählt. Jede Instanz zählt einzeln mit ihrer eigenen
# Upgrade-Stufe (Summe der Schritt-Boni bis zur Stufe, Wirkung auf alle Werte des Items).
#
# Erwartete Werte (aus der Config, von Hand): Basis aus character_config.tres (Leben 100,
# Regeneration 0, Krit-Chance 0,05, Lebensraub 0, Abklingzeit 0). Rüstung und Schmuck haben keine
# festen Werte (PRD Item-Affixe 4.1); die Tests geben jedem Stück ausdrückliche Würfe
# (`SaveFixture.rolled_piece`, gear_affix_config.tres, Grundwert mal 1,5):
#   - Helm (gear_head): Grundwert Leben T6, Wurf 0: 6 * 1,5 = 9 Leben; Affix Lebensregeneration
#     T6, Wurf 0: 0,04.
#   - Schulterplatten (gear_shoulders): Grundwert Leben T5, Wurf 0: 12 * 1,5 = 18 Leben; Affix
#     Lebensregeneration T5, Wurf 0: 0,08.
#   - Warlock-Ring: Grundwert Krit-Chance T4, Wurf 0: 0,024 * 1,5 = 0,036; Affix
#     Abklingzeitverringerung T4, Wurf 0: 0,024.
# Upgrades hat nur noch Boss-Beute: warlock_ring drei Schritte mit je +5 %.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _hat_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(&"life", 6, 0.0, [SaveFixture.rolled(&"life_regen", 6, 0.0)])


func _shoulder_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(&"life", 5, 0.0, [SaveFixture.rolled(&"life_regen", 5, 0.0)])


func _ring_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"crit_chance", 4, 0.0, [SaveFixture.rolled(&"cooldown_reduction", 4, 0.0)]
	)


## Die gewürfelten Werte je Instanz-ID als Bestand.
func _gear(values_by_instance_id: Dictionary[String, ItemAffixes]) -> GearAffixStore:
	var gear := GearAffixStore.create_empty()
	for instance_id in values_by_instance_id:
		gear = gear.with_piece(instance_id, values_by_instance_id[instance_id])
	return gear


func _final_stats(
	active_grid: Array[GridItemEntry],
	values_by_instance_id: Dictionary[String, ItemAffixes] = {},
	item_upgrades: Dictionary[String, int] = {}
) -> FinalStats:
	return CharacterStats.compute_final_stats(
		active_grid,
		item_upgrades,
		_game_content,
		{},
		null,
		null,
		{},
		{},
		0,
		null,
		_gear(values_by_instance_id)
	)


func _base(stat_key: Stats.StatKey) -> float:
	return _game_content.character_config.get_range(stat_key).default_value


func _entries(entries: Array[GridItemEntry]) -> Array[GridItemEntry]:
	return entries


func test_without_equipment_the_final_stats_are_the_base_stats() -> void:
	var final_stats := _final_stats([])

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_almost_eq(
			final_stats.get_breakdown(stat_key).total,
			_base(stat_key),
			CLOSE_ENOUGH,
			Stats.get_key_name(stat_key)
		)


func test_equipment_in_the_active_grid_changes_the_final_stats() -> void:
	var active_grid := _entries([GridFixture.entry("hat-1", "gear_head", 0, 0)])

	var final_stats := _final_stats(active_grid, {"hat-1": _hat_values()})

	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP) + 9.0, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.hp_regen.total, _base(Stats.StatKey.HP_REGEN) + 0.04, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.max_hp.flat_bonus, 9.0, CLOSE_ENOUGH)


func test_a_piece_without_rolled_values_gives_nothing() -> void:
	# Die Definition eines Stücks trägt keine Werte: Ohne Eintrag im Bestand zählt es nicht.
	var active_grid := _entries([GridFixture.entry("hat-1", "gear_head", 0, 0)])

	var final_stats := _final_stats(active_grid)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_almost_eq(
			final_stats.get_breakdown(stat_key).total,
			_base(stat_key),
			CLOSE_ENOUGH,
			Stats.get_key_name(stat_key)
		)


func test_a_boss_item_flows_into_every_stat_it_rolled() -> void:
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])

	var final_stats := _final_stats(active_grid, {"ring-1": _ring_values()})

	assert_almost_eq(
		final_stats.crit_chance.total, _base(Stats.StatKey.CRIT_CHANCE) + 0.036, CLOSE_ENOUGH
	)
	assert_almost_eq(
		final_stats.cooldown_reduction.total,
		_base(Stats.StatKey.COOLDOWN_REDUCTION) + 0.024,
		CLOSE_ENOUGH
	)
	assert_almost_eq(final_stats.lifesteal.total, _base(Stats.StatKey.LIFESTEAL), CLOSE_ENOUGH)
	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP), CLOSE_ENOUGH)


func test_two_items_add_up() -> void:
	var active_grid := _entries(
		[
			GridFixture.entry("hat-1", "gear_head", 0, 0),
			GridFixture.entry("shoulders-1", "gear_shoulders", 2, 0)
		]
	)

	var final_stats := _final_stats(
		active_grid, {"hat-1": _hat_values(), "shoulders-1": _shoulder_values()}
	)

	# 9 + 18 Leben, 0,04 + 0,08 Regeneration.
	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP) + 27.0, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.hp_regen.total, _base(Stats.StatKey.HP_REGEN) + 0.12, CLOSE_ENOUGH)


func test_the_upgrade_level_of_an_instance_raises_every_value_of_that_item() -> void:
	# warlock_ring Stufe 2: +5 % und +5 % = +10 %: 0,036 * 1,1 = 0,0396 Krit-Chance,
	# 0,024 * 1,1 = 0,0264 Abklingzeitverringerung.
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])
	var upgrades: Dictionary[String, int] = {"ring-1": 2}

	var final_stats := _final_stats(active_grid, {"ring-1": _ring_values()}, upgrades)

	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.0396, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.cooldown_reduction.flat_bonus, 0.0264, CLOSE_ENOUGH)


func test_every_instance_counts_with_its_own_upgrade_level_and_its_own_values() -> void:
	# Zwei Warlock-Ringe: ring-1 auf Stufe 3 (+15 %), ring-2 unverbessert:
	# 0,036 * 1,15 + 0,036 = 0,0774.
	var active_grid := _entries(
		[
			GridFixture.entry("ring-1", "warlock_ring", 0, 0),
			GridFixture.entry("ring-2", "warlock_ring", 2, 0)
		]
	)
	var upgrades: Dictionary[String, int] = {"ring-1": 3}

	var final_stats := _final_stats(
		active_grid, {"ring-1": _ring_values(), "ring-2": _ring_values()}, upgrades
	)

	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.0774, CLOSE_ENOUGH)


func test_the_upgrade_steps_of_a_boss_item_are_flat_percentages() -> void:
	# warlock_ring Stufe 3: 3 x +5 % = +15 %: 0,036 * 1,15 = 0,0414 Krit-Chance.
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])
	var upgrades: Dictionary[String, int] = {"ring-1": 3}

	var final_stats := _final_stats(active_grid, {"ring-1": _ring_values()}, upgrades)

	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.0414, CLOSE_ENOUGH)


func test_an_upgrade_entry_for_an_instance_outside_the_active_grid_does_nothing() -> void:
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])
	var upgrades: Dictionary[String, int] = {"in-the-storage": 3}

	var final_stats := _final_stats(active_grid, {"ring-1": _ring_values()}, upgrades)

	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.036, CLOSE_ENOUGH)


func test_rolled_values_of_an_instance_outside_the_active_grid_do_nothing() -> void:
	var active_grid := _entries([GridFixture.entry("hat-1", "gear_head", 0, 0)])

	var final_stats := _final_stats(
		active_grid, {"hat-1": _hat_values(), "in-the-storage": _shoulder_values()}
	)

	assert_almost_eq(final_stats.max_hp.flat_bonus, 9.0, CLOSE_ENOUGH)


func test_a_level_above_the_highest_step_counts_only_up_to_the_highest_step() -> void:
	# Nach einer Config-Kürzung: warlock_ring hat drei Schritte (+15 %), Stufe 9 zählt wie Stufe 3.
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])
	var upgrades: Dictionary[String, int] = {"ring-1": 9}

	var final_stats := _final_stats(active_grid, {"ring-1": _ring_values()}, upgrades)

	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.0414, CLOSE_ENOUGH)


func test_the_function_changes_neither_the_grid_nor_the_upgrades() -> void:
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])
	var upgrades: Dictionary[String, int] = {"ring-1": 2}

	_final_stats(active_grid, {"ring-1": _ring_values()}, upgrades)

	assert_eq(GridFixture.describe(active_grid), ["ring-1:warlock_ring@0,0/0"])
	assert_eq(upgrades, {"ring-1": 2})
