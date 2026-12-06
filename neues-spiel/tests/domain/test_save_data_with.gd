extends GutTest

# Neu, ohne TS-Vorlage: Ein `SaveData` wird nie verändert (Wertobjekt, siehe save_data.gd).
# `GameState` (Phase 5a) ersetzt seinen Stand nach jeder Aktion durch ein neues Objekt; die
# `with_*`-Methoden geben eines zurück, in dem genau ein Teil ausgetauscht ist. Alle anderen Teile
# sind dieselben Objekte wie im alten (nichts wird kopiert), das alte bleibt unverändert.


func _base() -> SaveData:
	return SaveFixture.rich_save()


## Alle Teile außer dem genannten sind dieselben Objekte. Die Raster und die Taschen-Inhalte stecken
## im Besitz (`holdings`): Ändert ein `with_active_grid` das aktive Raster, ist `holdings` neu, aber
## das Lager und die Taschen-Inhalte darin sind dieselben Listen.
func _assert_everything_but(changed: SaveData, original: SaveData, excluded_part: String) -> void:
	var parts: Array[String] = [
		"skills",
		"account_stats",
		"item_upgrades",
		"boss_records",
	]
	for part in parts:
		if part != excluded_part:
			assert_same(changed.get(part), original.get(part), part)
	if excluded_part != "holdings":
		for grid_part: String in ["active_grid", "storage_grid"]:
			if grid_part != excluded_part:
				assert_same(changed.get(grid_part), original.get(grid_part), grid_part)
		assert_same(changed.holdings.bag_contents, original.holdings.bag_contents, "bag_contents")
	if excluded_part != "boss_loot_claim_count":
		assert_eq(changed.boss_loot_claim_count, original.boss_loot_claim_count)


func test_with_skills_replaces_only_the_skills() -> void:
	var original := _base()
	var new_skills := SkillSet.create_initial()

	var changed := original.with_skills(new_skills)

	assert_same(changed.skills, new_skills)
	assert_ne(original.skills, new_skills)
	_assert_everything_but(changed, original, "skills")


func test_with_holdings_replaces_only_the_holdings() -> void:
	var original := _base()
	var new_holdings := ItemHoldings.create_empty()

	var changed := original.with_holdings(new_holdings)

	assert_same(changed.holdings, new_holdings)
	assert_eq(original.holdings.count_of("raw_ore_copper"), 12)
	_assert_everything_but(changed, original, "holdings")


func test_with_active_grid_replaces_only_the_active_grid() -> void:
	var original := _base()
	var new_grid: Array[GridItemEntry] = []

	var changed := original.with_active_grid(new_grid)

	assert_same(changed.active_grid, new_grid)
	assert_eq(original.active_grid.size(), 1)
	_assert_everything_but(changed, original, "active_grid")


func test_with_storage_grid_replaces_only_the_storage_grid() -> void:
	var original := _base()
	var new_grid: Array[GridItemEntry] = []

	var changed := original.with_storage_grid(new_grid)

	assert_same(changed.storage_grid, new_grid)
	assert_eq(original.storage_grid.size(), 5)
	_assert_everything_but(changed, original, "storage_grid")


func test_with_account_stats_replaces_only_the_account_stats() -> void:
	var original := _base()
	var new_stats := AccountStats.create_empty()

	var changed := original.with_account_stats(new_stats)

	assert_same(changed.account_stats, new_stats)
	assert_eq(original.account_stats.equipment_crafted_count, 2)
	_assert_everything_but(changed, original, "account_stats")


func test_with_item_upgrades_replaces_only_the_upgrades() -> void:
	var original := _base()
	var new_upgrades: Dictionary[String, int] = {"boss-loot-0": 3}

	var changed := original.with_item_upgrades(new_upgrades)

	assert_same(changed.item_upgrades, new_upgrades)
	assert_eq(original.item_upgrades["boss-loot-0"], 1)
	_assert_everything_but(changed, original, "item_upgrades")


func test_with_boss_records_replaces_only_the_boss_records() -> void:
	var original := _base()
	var new_records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(9, 4, 90000, 1, "0.1.0")
	}

	var changed := original.with_boss_records(new_records)

	assert_same(changed.boss_records, new_records)
	assert_eq(original.boss_records["warlock"].attempts, 5)
	_assert_everything_but(changed, original, "boss_records")


func test_with_boss_loot_claim_count_replaces_only_the_counter() -> void:
	var original := _base()

	var changed := original.with_boss_loot_claim_count(5)

	assert_eq(changed.boss_loot_claim_count, 5)
	assert_eq(original.boss_loot_claim_count, 1)
	_assert_everything_but(changed, original, "boss_loot_claim_count")


func test_every_with_method_returns_a_new_object() -> void:
	var original := _base()

	assert_ne(original.with_skills(original.skills), original)
	assert_ne(original.with_boss_loot_claim_count(1), original)


func test_with_methods_can_be_chained() -> void:
	var original := _base()

	var changed := original.with_boss_loot_claim_count(7).with_holdings(ItemHoldings.create_empty())

	assert_eq(changed.boss_loot_claim_count, 7)
	assert_eq(changed.holdings.get_quantities(), {})
	assert_same(changed.skills, original.skills)
