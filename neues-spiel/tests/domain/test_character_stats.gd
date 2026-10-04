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
# Regeneration 0, Krit-Chance 0,05, Lebensraub 0, Abklingzeit 0). iron_hat (Kupferhut): +5 Leben,
# +0,05 Regeneration. iron_shoulders: +15 Leben, +0,15 Regeneration. warlock_ring: +0,05
# Krit-Chance, +0,05 Lebensraub, +0,05 Abklingzeit. Upgrades von iron_hat und warlock_ring: je drei
# Schritte, iron_hat +5/+10/+15 %, warlock_ring +5/+5/+5 %.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _final_stats(
	active_grid: Array[GridItemEntry], item_upgrades: Dictionary[String, int] = {}
) -> FinalStats:
	return CharacterStats.compute_final_stats(active_grid, item_upgrades, _game_content)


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
	var active_grid := _entries([GridFixture.entry("hat-1", "iron_hat", 0, 0)])

	var final_stats := _final_stats(active_grid)

	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP) + 5.0, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.hp_regen.total, _base(Stats.StatKey.HP_REGEN) + 0.05, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.max_hp.flat_bonus, 5.0, CLOSE_ENOUGH)


func test_a_boss_item_flows_into_every_stat_it_defines() -> void:
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])

	var final_stats := _final_stats(active_grid)

	assert_almost_eq(
		final_stats.crit_chance.total, _base(Stats.StatKey.CRIT_CHANCE) + 0.05, CLOSE_ENOUGH
	)
	assert_almost_eq(
		final_stats.lifesteal.total, _base(Stats.StatKey.LIFESTEAL) + 0.05, CLOSE_ENOUGH
	)
	assert_almost_eq(
		final_stats.cooldown_reduction.total,
		_base(Stats.StatKey.COOLDOWN_REDUCTION) + 0.05,
		CLOSE_ENOUGH
	)
	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP), CLOSE_ENOUGH)


func test_two_items_add_up() -> void:
	var active_grid := _entries(
		[
			GridFixture.entry("hat-1", "iron_hat", 0, 0),
			GridFixture.entry("shoulders-1", "iron_shoulders", 2, 0)
		]
	)

	var final_stats := _final_stats(active_grid)

	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP) + 20.0, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.hp_regen.total, _base(Stats.StatKey.HP_REGEN) + 0.20, CLOSE_ENOUGH)


func test_the_upgrade_level_of_an_instance_raises_every_value_of_that_item() -> void:
	# iron_hat Stufe 2: +5 % und +10 % = +15 %: 5 * 1,15 = 5,75 Leben, 0,05 * 1,15 = 0,0575
	# Regeneration.
	var active_grid := _entries([GridFixture.entry("hat-1", "iron_hat", 0, 0)])
	var upgrades: Dictionary[String, int] = {"hat-1": 2}

	var final_stats := _final_stats(active_grid, upgrades)

	assert_almost_eq(final_stats.max_hp.total, _base(Stats.StatKey.MAX_HP) + 5.75, CLOSE_ENOUGH)
	assert_almost_eq(
		final_stats.hp_regen.total, _base(Stats.StatKey.HP_REGEN) + 0.0575, CLOSE_ENOUGH
	)


func test_every_instance_counts_with_its_own_upgrade_level() -> void:
	# Zwei Kupferhüte: hat-1 auf Stufe 3 (+5 +10 +15 = +30 %), hat-2 unverbessert: 5 * 1,3 + 5 = 11,5.
	var active_grid := _entries(
		[GridFixture.entry("hat-1", "iron_hat", 0, 0), GridFixture.entry("hat-2", "iron_hat", 2, 0)]
	)
	var upgrades: Dictionary[String, int] = {"hat-1": 3}

	var final_stats := _final_stats(active_grid, upgrades)

	assert_almost_eq(final_stats.max_hp.flat_bonus, 11.5, CLOSE_ENOUGH)


func test_the_upgrade_steps_of_a_boss_item_are_flat_percentages() -> void:
	# warlock_ring Stufe 3: 3 x +5 % = +15 %: 0,05 * 1,15 = 0,0575 Krit-Chance.
	var active_grid := _entries([GridFixture.entry("ring-1", "warlock_ring", 0, 0)])
	var upgrades: Dictionary[String, int] = {"ring-1": 3}

	var final_stats := _final_stats(active_grid, upgrades)

	assert_almost_eq(final_stats.crit_chance.flat_bonus, 0.0575, CLOSE_ENOUGH)


func test_an_upgrade_entry_for_an_instance_outside_the_active_grid_does_nothing() -> void:
	var active_grid := _entries([GridFixture.entry("hat-1", "iron_hat", 0, 0)])
	var upgrades: Dictionary[String, int] = {"in-the-storage": 3}

	var final_stats := _final_stats(active_grid, upgrades)

	assert_almost_eq(final_stats.max_hp.flat_bonus, 5.0, CLOSE_ENOUGH)


func test_a_level_above_the_highest_step_counts_only_up_to_the_highest_step() -> void:
	# Nach einer Config-Kürzung: iron_hat hat drei Schritte (+30 %), Stufe 9 zählt wie Stufe 3.
	var active_grid := _entries([GridFixture.entry("hat-1", "iron_hat", 0, 0)])
	var upgrades: Dictionary[String, int] = {"hat-1": 9}

	var final_stats := _final_stats(active_grid, upgrades)

	assert_almost_eq(final_stats.max_hp.flat_bonus, 6.5, CLOSE_ENOUGH)


func test_the_function_changes_neither_the_grid_nor_the_upgrades() -> void:
	var active_grid := _entries([GridFixture.entry("hat-1", "iron_hat", 0, 0)])
	var upgrades: Dictionary[String, int] = {"hat-1": 2}

	_final_stats(active_grid, upgrades)

	assert_eq(GridFixture.describe(active_grid), ["hat-1:iron_hat@0,0/0"])
	assert_eq(upgrades, {"hat-1": 2})
