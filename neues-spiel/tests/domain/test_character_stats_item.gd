extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle rechnen `ItemTooltip.tsx`, `InventoryGrids.tsx` und
# `UpgradePanel.tsx` die Werte eines Items mit `scaleItemStats(def.stats,
# getUpgradeBonusPercent(...))` jeweils selbst aus. Hier ist es eine Funktion,
# `CharacterStats.compute_item_stats`: die Werte eines Items auf einer Upgrade-Stufe, für Tooltip
# und Verbessern-Fenster. Sie nimmt dieselben beiden Schritte wie `compute_final_stats`
# (`ItemUpgrade.get_upgrade_bonus_percent` summiert die Schritte der `ItemUpgradeConfig`,
# `StatCalculator.scale_item_stats` wendet sie auf alle Werte an), damit die Anzeige am Item und die
# Charakterwerte nie auseinanderlaufen (Beschluss 40, Regel 9).
#
# Erwartete Werte (aus der Config, von Hand): iron_hat (Kupferhut): +5 Leben, +0,05 Regeneration;
# drei Upgrade-Schritte +5/+10/+15 %, also Gesamtbonus +5 % (Stufe 1), +15 % (Stufe 2), +30 % (Stufe
# 3). warlock_ring: +0,05 Krit-Chance, +0,05 Lebensraub, +0,05 Abklingzeit; Schritte +5/+5/+5 %.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _item_stats(item_id: String, upgrade_level: int) -> StatBlock:
	return CharacterStats.compute_item_stats(item_id, upgrade_level, _game_content)


func test_an_item_without_upgrades_has_its_own_values() -> void:
	var stats := _item_stats("iron_hat", 0)

	assert_almost_eq(stats.max_hp, 5.0, CLOSE_ENOUGH)
	assert_almost_eq(stats.hp_regen, 0.05, CLOSE_ENOUGH)
	assert_eq(stats.attack_damage, 0.0)


func test_level_one_raises_every_value_by_five_percent() -> void:
	var stats := _item_stats("iron_hat", 1)

	assert_almost_eq(stats.max_hp, 5.25, CLOSE_ENOUGH)
	assert_almost_eq(stats.hp_regen, 0.0525, CLOSE_ENOUGH)


func test_the_steps_add_up() -> void:
	# Stufe 2 = +5 % + 10 % = +15 %, Stufe 3 = +30 %.
	assert_almost_eq(_item_stats("iron_hat", 2).max_hp, 5.75, CLOSE_ENOUGH)
	assert_almost_eq(_item_stats("iron_hat", 3).max_hp, 6.5, CLOSE_ENOUGH)


func test_the_bonus_works_on_every_value_of_the_item() -> void:
	var stats := _item_stats("warlock_ring", 2)

	# +5 % + 5 % = +10 % auf je 0,05.
	assert_almost_eq(stats.crit_chance, 0.055, CLOSE_ENOUGH)
	assert_almost_eq(stats.lifesteal, 0.055, CLOSE_ENOUGH)
	assert_almost_eq(stats.cooldown_reduction, 0.055, CLOSE_ENOUGH)
	assert_eq(stats.max_hp, 0.0)


func test_a_level_above_the_config_counts_up_to_the_last_step() -> void:
	# `get_upgrade_bonus_percent` zählt nur bis zum letzten vorhandenen Schritt (Stufe 9 = Stufe 3).
	assert_almost_eq(_item_stats("iron_hat", 9).max_hp, 6.5, CLOSE_ENOUGH)


func test_a_negative_level_counts_as_no_upgrade() -> void:
	assert_almost_eq(_item_stats("iron_hat", -1).max_hp, 5.0, CLOSE_ENOUGH)


func test_an_unknown_item_has_no_values() -> void:
	var stats := _item_stats("no_such_item", 1)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_a_raw_material_has_no_values() -> void:
	var stats := _item_stats("ingot_copper", 0)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_the_result_is_a_new_block_and_leaves_the_config_unchanged() -> void:
	var item_stats_before := (_game_content.get_item("iron_hat") as GridEquipmentItemDef).stats

	var upgraded := _item_stats("iron_hat", 3)

	assert_ne(upgraded, item_stats_before)
	assert_almost_eq(item_stats_before.max_hp, 5.0, CLOSE_ENOUGH, "die Config bleibt unverändert")


func test_the_item_shows_exactly_what_it_adds_to_the_final_stats() -> void:
	# Keine zweite Rechnung: Der Beitrag eines Items zu den Endwerten (flat_bonus) ist, Wert für Wert,
	# das, was die Anzeige am Item nennt.
	for upgrade_level in 4:
		var upgrades: Dictionary[String, int] = {"hat-1": upgrade_level}
		var active_grid: Array[GridItemEntry] = [GridFixture.entry("hat-1", "iron_hat", 0, 0)]

		var final_stats := CharacterStats.compute_final_stats(active_grid, upgrades, _game_content)
		var item_stats := _item_stats("iron_hat", upgrade_level)

		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_almost_eq(
				item_stats.get_value(stat_key),
				final_stats.get_breakdown(stat_key).flat_bonus,
				CLOSE_ENOUGH,
				"%s auf Stufe %d" % [Stats.get_key_name(stat_key), upgrade_level]
			)


func test_the_ring_shows_exactly_what_it_adds_to_the_final_stats() -> void:
	var upgrades: Dictionary[String, int] = {"ring-1": 3}
	var active_grid: Array[GridItemEntry] = [GridFixture.entry("ring-1", "warlock_ring", 0, 0)]

	var final_stats := CharacterStats.compute_final_stats(active_grid, upgrades, _game_content)
	var item_stats := _item_stats("warlock_ring", 3)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_almost_eq(
			item_stats.get_value(stat_key),
			final_stats.get_breakdown(stat_key).flat_bonus,
			CLOSE_ENOUGH,
			Stats.get_key_name(stat_key)
		)


func test_equipment_without_a_stat_block_has_no_values() -> void:
	# Ein Config-Fehler (Pflichtfeld `stats` fehlt, `GameContent.validate()` meldet es) darf die
	# Anzeige nicht abstürzen lassen.
	var content := ContentFixture.build_content()
	(content.get_item("iron_hat") as GridEquipmentItemDef).stats = null

	var stats := CharacterStats.compute_item_stats("iron_hat", 1, content)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))
