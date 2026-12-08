extends SaveReaderTestCase

# Neu (PRD Karten, Builds und Entwicklungen 10.5, Etappe A7): Version 38 → 39 gibt den
# Account-Stats die Zähler der Meilensteine, alle bei 0. Ein echtes Dokument der Version 38 lädt
# danach ohne Verlust; ein negativer Zähler wird gemeldet.


## Ein Dokument der Version 38: das aktuelle Format ohne die Zähler der Meilensteine.
func _document_of_version_38() -> Dictionary:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 38
	(document["account_stats"] as Dictionary).erase("milestones")
	return document


func test_version_38_gets_empty_milestones() -> void:
	var old_document := _document_of_version_38()
	var copy := old_document.duplicate(true)

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(old_document, copy, "das übergebene Dokument bleibt unverändert")
	assert_eq(upgraded["schema_version"], 39)
	var milestones: Dictionary = upgraded["account_stats"]["milestones"]
	assert_eq([milestones["shocked_kills"], milestones["frozen_kills"]], [0, 0])
	assert_eq(milestones["crit_hits"], 0)
	assert_eq(milestones["waypoint_picks"], {})
	assert_eq(milestones["start_spell_runs"], {})
	assert_eq(milestones["maxed_option_runs"], {})


func test_a_save_of_version_38_loads_without_loss() -> void:
	var loaded := assert_loaded(read_document(SaveFixture.through_json(_document_of_version_38())))

	var stats := loaded.account_stats
	assert_eq([stats.dungeon_kill_count, stats.dungeon_best_kills], [17, 40])
	assert_eq(stats.milestones.crit_hits, 0)
	assert_eq(stats.milestones.waypoint_picks, {} as Dictionary[String, int])


func test_version_38_without_readable_account_stats_only_gets_the_new_version() -> void:
	var old_document := _document_of_version_38()
	old_document["account_stats"] = "x"

	var upgraded := SaveMigration.upgrade(old_document)

	assert_eq(upgraded["schema_version"], 39)
	assert_eq(upgraded["account_stats"], "x")


func test_the_milestones_survive_the_round_trip() -> void:
	var original := SaveFixture.rich_save()

	var reloaded := assert_loaded(read_document(SaveFixture.through_json(original.to_dict())))

	var milestones := reloaded.account_stats.milestones
	assert_eq(
		[milestones.shocked_kills, milestones.frozen_kills, milestones.crit_hits], [3, 1, 250]
	)
	assert_eq(milestones.waypoint_picks["path_storm_archer"], 1)
	assert_eq(milestones.start_spell_runs["fireball"], 2)


func test_a_negative_milestone_counter_is_reported() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["milestones"]["crit_hits"] = -1

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_ACCOUNT_STATS, "milestones.crit_hits"
	)


func test_a_missing_milestone_field_is_reported() -> void:
	var document := SaveFixture.rich_document()
	(document["account_stats"]["milestones"] as Dictionary).erase("frozen_kills")

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "milestones")
