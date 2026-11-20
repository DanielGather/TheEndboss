extends SaveReaderTestCase

# PRD_Beute_Fortschrittskette 7.5 und 14: Die Account-Stats zählen ab Schema 18 die gebuchten
# Dungeon-Läufe und die Schatz-Goblins (erschienen, erlegt, entkommen). Die Migration 17 → 18 setzt
# alles auf 0; ein negativer Zähler wird abgelehnt.


func _stats_with_goblins() -> AccountStats:
	# 5 gefertigte Stücke: Der Test-Spielstand vergibt crafted-0 und crafted-1.
	return AccountStats.create(5, 2.0, 3, 4, 5, 6, 7, TreasureGoblinStats.create(3, 2, 1))


func test_runs_and_goblins_survive_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(
		SaveFixture.rich_save().with_account_stats(_stats_with_goblins()).to_dict()
	)

	var stats := assert_loaded(read_document(document)).account_stats

	assert_eq(stats.dungeon_run_count, 7)
	assert_eq(
		[
			stats.treasure_goblins.seen,
			stats.treasure_goblins.killed,
			stats.treasure_goblins.escaped
		],
		[3, 2, 1]
	)


func test_a_new_game_starts_at_zero() -> void:
	var stats := SaveData.create_new(SaveFixture.load_content()).account_stats

	assert_eq(stats.dungeon_run_count, 0)
	assert_eq(stats.treasure_goblins.seen, 0)


func test_a_run_adds_one_run_and_its_goblins_and_keeps_the_rest() -> void:
	var stats := AccountStats.add_dungeon_run(
		_stats_with_goblins(), TreasureGoblinStats.create(1, 0, 1)
	)

	assert_eq(stats.dungeon_run_count, 8)
	assert_eq([stats.treasure_goblins.seen, stats.treasure_goblins.escaped], [4, 2])
	assert_eq(stats.dungeon_kill_count, 3)
	var after_fight := AccountStats.add_combat_run_totals(
		stats, CombatRunTotals.create(1.0, 1, 1, 1, {} as Dictionary[StringName, int])
	)
	assert_eq(after_fight.dungeon_run_count, 8, "ein Kampf ändert die Läufe nicht")
	assert_eq(after_fight.treasure_goblins.seen, 4)
	assert_eq(AccountStats.add_crafted_equipment(stats).treasure_goblins.killed, 2)


func test_a_version_17_document_starts_at_zero() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 17
	for key: String in [
		"dungeon_run_count",
		"treasure_goblins_seen",
		"treasure_goblins_killed",
		"treasure_goblins_escaped",
	]:
		(document["account_stats"] as Dictionary).erase(key)

	var upgraded: Dictionary = SaveMigration.upgrade(document)
	var loaded := assert_loaded(read_document(document))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded["account_stats"]["treasure_goblins_seen"], 0)
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")
	assert_eq(loaded.account_stats.dungeon_run_count, 0)


func test_a_negative_count_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["treasure_goblins_killed"] = -1

	assert_rejected(
		read_structure(document),
		ErrorCodes.SAVE_INVALID_ACCOUNT_STATS,
		"account_stats.treasure_goblins_killed"
	)
