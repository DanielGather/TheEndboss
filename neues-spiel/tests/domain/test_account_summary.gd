extends GutTest

# Portiert aus AccountStatsPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür). Das
# Panel zeigt sechs Zahlen: Gesamtlevel (`total_character_level`), gefertigte Ausrüstung, Boss-
# Versuche und -Siege (`AccountStatsViewRow`, in der Referenz Server-Werte), Schaden insgesamt und
# Dungeon-Kills (`accountStats`). Lokal gibt es keine View: `AccountSummary.from_save_data` rechnet
# alle sechs aus dem Spielstand. Das Gesamtlevel ist die Summe der Level von Schmelzen und Schmieden
# (Beschluss 37), Boss-Versuche und -Siege sind die Summen über `boss_records` (Beschluss 9).
#
# Erwartete Zahlen aus `SaveFixture.rich_save()` (Kopf von save_fixture.gd): Schmelzen Level 3,
# Schmieden Level 2, 2 gefertigt, 480,5 Schaden, 17 Kills, Warlock 5 Versuche und 2 Siege.


func _save_with_bosses(records: Dictionary[String, BossRecord]) -> SaveData:
	var rich := SaveFixture.rich_save()
	return SaveData.create(
		rich.skills,
		rich.inventory,
		rich.active_grid,
		rich.storage_grid,
		rich.account_stats,
		rich.item_upgrades,
		records,
		rich.boss_loot_claim_count
	)


func test_the_total_level_is_the_sum_of_the_skill_levels() -> void:
	var summary := AccountSummary.from_save_data(SaveFixture.rich_save())

	assert_eq(summary.total_level, 6, "3 (Schmelzen) + 2 (Schmieden) + 1 (Juwelier)")


func test_the_counters_come_from_the_account_stats() -> void:
	var summary := AccountSummary.from_save_data(SaveFixture.rich_save())

	assert_eq(summary.equipment_crafted_count, 2)
	assert_almost_eq(summary.total_damage_dealt, 480.5, 0.0001)
	assert_eq(summary.dungeon_kill_count, 17)


func test_the_boss_numbers_come_from_the_boss_records() -> void:
	var summary := AccountSummary.from_save_data(SaveFixture.rich_save())

	assert_eq(summary.boss_attempts, 5)
	assert_eq(summary.boss_wins, 2)


func test_the_boss_numbers_add_up_over_all_bosses() -> void:
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2, 90000, 1, "0.1.0"),
		"other_boss": BossRecord.create(3, 3, 90000, 1, "0.1.0")
	}

	var summary := AccountSummary.from_save_data(_save_with_bosses(records))

	assert_eq(summary.boss_attempts, 8)
	assert_eq(summary.boss_wins, 5)


func test_without_any_boss_record_the_boss_numbers_are_zero() -> void:
	var summary := AccountSummary.from_save_data(_save_with_bosses({}))

	assert_eq(summary.boss_attempts, 0)
	assert_eq(summary.boss_wins, 0)


func test_a_new_character_has_level_three_and_no_counters() -> void:
	var content := SaveFixture.load_content()

	var summary := AccountSummary.from_save_data(SaveData.create_new(content))

	assert_eq(summary.total_level, 3)
	assert_eq(summary.equipment_crafted_count, 0)
	assert_eq(summary.boss_attempts, 0)
	assert_eq(summary.boss_wins, 0)
	assert_eq(summary.total_damage_dealt, 0.0)
	assert_eq(summary.dungeon_kill_count, 0)


func test_the_summary_does_not_change_the_save() -> void:
	var save_data := SaveFixture.rich_save()
	var document_before := save_data.to_dict()

	AccountSummary.from_save_data(save_data)

	assert_eq(save_data.to_dict(), document_before)


func test_the_summary_carries_play_time_and_dungeon_bests() -> void:
	var summary := AccountSummary.from_save_data(SaveFixture.rich_save())

	assert_eq(summary.play_time_ms, 3600000)
	assert_eq(summary.dungeon_best_survival_ms, 125000)
	assert_eq(summary.dungeon_best_kills, 40)
