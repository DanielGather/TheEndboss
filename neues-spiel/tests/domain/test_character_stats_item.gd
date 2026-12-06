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
# Erwartete Werte (aus der Config, von Hand): Ein Stück hat keine festen Werte, nur gewürfelte (PRD
# Item-Affixe 4.1). Der Warlock-Ring der Tests: Grundwert Krit-Chance T4, Wurf 0: 0,024 * 1,5 =
# 0,036; Affix Abklingzeitverringerung T4, Wurf 0: 0,024 (gear_affix_config.tres). Seine
# Upgrade-Schritte: +5/+5/+5 %, also Gesamtbonus +5 % (Stufe 1), +10 % (Stufe 2), +15 % (Stufe 3).
# Der Helm der Tests: Grundwert Leben T6, Wurf 0: 9 Leben; ohne Upgrade-Schritte.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _ring_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"crit_chance", 4, 0.0, [SaveFixture.rolled(&"cooldown_reduction", 4, 0.0)]
	)


func _hat_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(&"life", 6, 0.0)


func _item_stats(
	item_id: String, upgrade_level: int, item_affixes: ItemAffixes = null
) -> StatBlock:
	return CharacterStats.compute_item_stats(
		item_id, upgrade_level, _game_content, null, 1.0, null, item_affixes
	)


func _ring_stats(upgrade_level: int) -> StatBlock:
	return _item_stats("warlock_ring", upgrade_level, _ring_values())


func _final_stats(
	instance_id: String, item_id: String, item_affixes: ItemAffixes, upgrade_level: int
) -> FinalStats:
	var upgrades: Dictionary[String, int] = {instance_id: upgrade_level}
	var active_grid: Array[GridItemEntry] = [GridFixture.entry(instance_id, item_id, 0, 0)]
	return CharacterStats.compute_final_stats(
		active_grid,
		upgrades,
		_game_content,
		{},
		null,
		null,
		{},
		{},
		0,
		null,
		GearAffixStore.create_empty().with_piece(instance_id, item_affixes)
	)


func test_an_item_without_upgrades_has_its_rolled_values() -> void:
	var stats := _ring_stats(0)

	assert_almost_eq(stats.crit_chance, 0.036, CLOSE_ENOUGH)
	assert_almost_eq(stats.cooldown_reduction, 0.024, CLOSE_ENOUGH)
	assert_eq(stats.attack_damage, 0.0)


func test_a_piece_without_rolled_values_has_no_values() -> void:
	for item_id: String in ["gear_head", "warlock_ring"]:
		var stats := _item_stats(item_id, 0)

		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_eq(stats.get_value(stat_key), 0.0, "%s %s" % [item_id, stat_key])


func test_level_one_raises_every_value_by_five_percent() -> void:
	var stats := _ring_stats(1)

	assert_almost_eq(stats.crit_chance, 0.0378, CLOSE_ENOUGH)
	assert_almost_eq(stats.cooldown_reduction, 0.0252, CLOSE_ENOUGH)


func test_the_steps_add_up() -> void:
	# Stufe 2 = +5 % + 5 % = +10 %, Stufe 3 = +15 %.
	assert_almost_eq(_ring_stats(2).crit_chance, 0.0396, CLOSE_ENOUGH)
	assert_almost_eq(_ring_stats(3).crit_chance, 0.0414, CLOSE_ENOUGH)


func test_the_bonus_works_on_every_value_of_the_item() -> void:
	var stats := _ring_stats(2)

	# +5 % + 5 % = +10 % auf 0,036 und 0,024.
	assert_almost_eq(stats.crit_chance, 0.0396, CLOSE_ENOUGH)
	assert_almost_eq(stats.cooldown_reduction, 0.0264, CLOSE_ENOUGH)
	assert_eq(stats.max_hp, 0.0)


func test_a_level_above_the_config_counts_up_to_the_last_step() -> void:
	# `get_upgrade_bonus_percent` zählt nur bis zum letzten vorhandenen Schritt (Stufe 9 = Stufe 3).
	assert_almost_eq(_ring_stats(9).crit_chance, 0.0414, CLOSE_ENOUGH)


func test_a_negative_level_counts_as_no_upgrade() -> void:
	assert_almost_eq(_ring_stats(-1).crit_chance, 0.036, CLOSE_ENOUGH)


func test_a_neutral_piece_has_no_upgrade_steps() -> void:
	assert_almost_eq(_item_stats("gear_head", 0, _hat_values()).max_hp, 9.0, CLOSE_ENOUGH)
	assert_almost_eq(_item_stats("gear_head", 3, _hat_values()).max_hp, 9.0, CLOSE_ENOUGH)


func test_an_unknown_item_has_no_values() -> void:
	var stats := _item_stats("no_such_item", 1)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_a_raw_material_has_no_values() -> void:
	var stats := _item_stats("ingot_copper", 0)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_the_result_is_a_new_block_and_leaves_the_config_unchanged() -> void:
	var item_stats_before := (_game_content.get_item("warlock_ring") as GridEquipmentItemDef).stats

	var upgraded := _ring_stats(3)

	assert_ne(upgraded, item_stats_before)
	assert_eq(item_stats_before.crit_chance, 0.0, "die Config bleibt unverändert")


func test_the_item_shows_exactly_what_it_adds_to_the_final_stats() -> void:
	# Keine zweite Rechnung: Der Beitrag eines Items zu den Endwerten (flat_bonus) ist, Wert für Wert,
	# das, was die Anzeige am Item nennt.
	for upgrade_level in 4:
		var final_stats := _final_stats("ring-1", "warlock_ring", _ring_values(), upgrade_level)
		var item_stats := _ring_stats(upgrade_level)

		assert_gt(item_stats.crit_chance, 0.0)
		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_almost_eq(
				item_stats.get_value(stat_key),
				final_stats.get_breakdown(stat_key).flat_bonus,
				CLOSE_ENOUGH,
				"%s auf Stufe %d" % [Stats.get_key_name(stat_key), upgrade_level]
			)


func test_the_helm_shows_exactly_what_it_adds_to_the_final_stats() -> void:
	var final_stats := _final_stats("hat-1", "gear_head", _hat_values(), 0)
	var item_stats := _item_stats("gear_head", 0, _hat_values())

	assert_almost_eq(item_stats.max_hp, 9.0, CLOSE_ENOUGH)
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
	(content.get_item("gear_head") as GridEquipmentItemDef).stats = null

	var stats := CharacterStats.compute_item_stats("gear_head", 1, content)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))
