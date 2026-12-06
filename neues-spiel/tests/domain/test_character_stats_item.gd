extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle rechnen `ItemTooltip.tsx`, `InventoryGrids.tsx` und
# `UpgradePanel.tsx` die Werte eines Items jeweils selbst aus. Hier ist es eine Funktion,
# `CharacterStats.compute_item_stats`: die Werte eines Items für Tooltip und Detail-Fenster. Sie
# nimmt dieselbe Rechnung wie `compute_final_stats` (`StatCalculator.scale_item_stats`), damit die
# Anzeige am Item und die Charakterwerte nie auseinanderlaufen (Beschluss 40, Regel 9). Eine
# Upgrade-Stufe gibt es nicht mehr (PRD Item-Affixe 5).
#
# Erwartete Werte (aus der Config, von Hand): Ein Stück hat keine festen Werte, nur gewürfelte (PRD
# Item-Affixe 4.1). Der Warlock-Ring der Tests: Grundwert Krit-Chance T4, Wurf 0: 0,024 * 1,5 =
# 0,036; Affix Abklingzeitverringerung T4, Wurf 0: 0,024 (gear_affix_config.tres).
# Der Helm der Tests: Grundwert Leben T6, Wurf 0: 9 Leben.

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


func _item_stats(item_id: String, item_affixes: ItemAffixes = null) -> StatBlock:
	return CharacterStats.compute_item_stats(item_id, _game_content, null, 1.0, item_affixes)


func _ring_stats() -> StatBlock:
	return _item_stats("warlock_ring", _ring_values())


func _final_stats(instance_id: String, item_id: String, item_affixes: ItemAffixes) -> FinalStats:
	var active_grid: Array[GridItemEntry] = [GridFixture.entry(instance_id, item_id, 0, 0)]
	return CharacterStats.compute_final_stats(
		active_grid,
		_game_content,
		{},
		null,
		null,
		{},
		0,
		null,
		GearAffixStore.create_empty().with_piece(instance_id, item_affixes)
	)


func test_an_item_has_its_rolled_values() -> void:
	var stats := _ring_stats()

	assert_almost_eq(stats.crit_chance, 0.036, CLOSE_ENOUGH)
	assert_almost_eq(stats.cooldown_reduction, 0.024, CLOSE_ENOUGH)
	assert_eq(stats.attack_damage, 0.0)


func test_a_piece_without_rolled_values_has_no_values() -> void:
	for item_id: String in ["gear_head", "warlock_ring"]:
		var stats := _item_stats(item_id)

		for stat_key: Stats.StatKey in Stats.StatKey.values():
			assert_eq(stats.get_value(stat_key), 0.0, "%s %s" % [item_id, stat_key])


func test_an_unknown_item_has_no_values() -> void:
	var stats := _item_stats("no_such_item")

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_a_raw_material_has_no_values() -> void:
	var stats := _item_stats("ingot_copper")

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))


func test_the_result_is_a_new_block_and_leaves_the_config_unchanged() -> void:
	var item_stats_before := (_game_content.get_item("warlock_ring") as GridEquipmentItemDef).stats

	var shown := _ring_stats()

	assert_ne(shown, item_stats_before)
	assert_eq(item_stats_before.crit_chance, 0.0, "die Config bleibt unverändert")


func test_the_item_shows_exactly_what_it_adds_to_the_final_stats() -> void:
	# Keine zweite Rechnung: Der Beitrag eines Items zu den Endwerten (flat_bonus) ist, Wert für Wert,
	# das, was die Anzeige am Item nennt.
	var final_stats := _final_stats("ring-1", "warlock_ring", _ring_values())
	var item_stats := _ring_stats()

	assert_gt(item_stats.crit_chance, 0.0)
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_almost_eq(
			item_stats.get_value(stat_key),
			final_stats.get_breakdown(stat_key).flat_bonus,
			CLOSE_ENOUGH,
			Stats.get_key_name(stat_key)
		)


func test_the_helm_shows_exactly_what_it_adds_to_the_final_stats() -> void:
	var final_stats := _final_stats("hat-1", "gear_head", _hat_values())
	var item_stats := _item_stats("gear_head", _hat_values())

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

	var stats := CharacterStats.compute_item_stats("gear_head", content)

	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(stats.get_value(stat_key), 0.0, Stats.get_key_name(stat_key))
