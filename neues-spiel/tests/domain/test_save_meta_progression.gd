extends SaveReaderTestCase

# Neu (PRD Account-Meilensteine 4.4, 7): Gesamt-Kills und verteilte Punkte im Spielstand
# (Schema 12), die Migration von Version 11 und die Ablehnung kaputter Einträge. Seit Schema 14
# (Passivbaum, 15.11.2026) stehen dort auch die vergebenen Knoten.


func _save_with_meta() -> SaveData:
	var points: Dictionary[Stats.StatKey, int] = {
		Stats.StatKey.ATTACK_DAMAGE: 3, Stats.StatKey.CRIT_CHANCE: 2
	}
	return SaveFixture.rich_save().with_meta_progression(MetaProgressionState.create(4321, points))


func _document_with(meta: Variant) -> Dictionary:
	var document := SaveFixture.rich_document()
	document["meta_progression"] = meta
	return document


func test_the_progress_survives_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_meta().to_dict())

	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.total_kill_count, 4321)
	assert_eq(loaded.meta_progression.get_invested(Stats.StatKey.ATTACK_DAMAGE), 3)
	assert_eq(loaded.meta_progression.get_invested(Stats.StatKey.CRIT_CHANCE), 2)


func test_the_points_are_written_under_the_name_of_the_stat() -> void:
	var meta: Dictionary = _save_with_meta().to_dict()["meta_progression"]

	assert_eq(meta["total_kill_count"], 4321)
	assert_eq(meta["invested_points"], {"attack_damage": 3, "crit_chance": 2})


func test_a_new_game_starts_without_kills_and_points() -> void:
	var save_data := SaveData.create_new(SaveFixture.load_content())

	assert_eq(save_data.meta_progression.total_kill_count, 0)
	assert_eq(save_data.meta_progression.get_invested_total(), 0)


func test_a_version_11_document_gets_an_empty_block() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 11
	document.erase("meta_progression")

	var upgraded: Dictionary = SaveMigration.upgrade(document)
	var loaded := assert_loaded(read_document(document))

	assert_eq(
		upgraded["schema_version"], SaveData.SCHEMA_VERSION, "über 12 bis zur aktuellen Version"
	)
	assert_eq(
		upgraded["meta_progression"],
		{"total_kill_count": 0, "invested_points": {}, "passive_nodes": []}
	)
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")
	assert_eq(loaded.meta_progression.total_kill_count, 0)


func test_negative_kills_are_rejected() -> void:
	var document := _document_with(
		{"total_kill_count": -1, "invested_points": {}, "passive_nodes": []}
	)

	assert_rejected(
		read_structure(document), ErrorCodes.SAVE_INVALID_META_PROGRESSION, "total_kill_count"
	)


func test_an_unknown_stat_or_negative_points_are_rejected() -> void:
	assert_rejected(
		read_structure(
			_document_with(
				{"total_kill_count": 5, "invested_points": {"mana": 1}, "passive_nodes": []}
			)
		),
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"mana"
	)
	assert_rejected(
		read_structure(
			_document_with(
				{"total_kill_count": 5, "invested_points": {"max_hp": -1}, "passive_nodes": []}
			)
		),
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"max_hp"
	)


func test_a_broken_block_is_a_structure_error() -> void:
	assert_rejected(
		read_structure(_document_with({"total_kill_count": 5})),
		ErrorCodes.SAVE_INVALID_STRUCTURE,
		"invested_points"
	)
	assert_rejected(
		read_structure(_document_with([])), ErrorCodes.SAVE_INVALID_STRUCTURE, "meta_progression"
	)


# Passivbaum (Schema 14)


func test_the_allocated_passive_nodes_survive_saving_and_loading() -> void:
	var meta := MetaProgressionState.create(50).with_passive_nodes(
		PackedStringArray(["glut:path:0", "glut:path:1"])
	)
	var save_data := SaveFixture.rich_save().with_meta_progression(meta)

	var document: Variant = SaveFixture.through_json(save_data.to_dict())
	var loaded := assert_loaded(read_document(document))

	assert_eq(
		loaded.meta_progression.passive_node_ids, PackedStringArray(["glut:path:0", "glut:path:1"])
	)
	assert_eq(document["meta_progression"]["passive_nodes"], ["glut:path:0", "glut:path:1"])


func test_kills_and_points_keep_the_passive_nodes() -> void:
	var meta := MetaProgressionState.create(5).with_passive_nodes(PackedStringArray(["a"]))

	assert_eq(meta.with_kill_count(9).passive_node_ids, PackedStringArray(["a"]))
	assert_eq(
		meta.with_invested(Stats.StatKey.MAX_HP, 1).passive_node_ids, PackedStringArray(["a"])
	)


func test_a_version_13_document_gets_an_empty_list_of_passive_nodes() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 13
	document["meta_progression"] = {"total_kill_count": 7, "invested_points": {}}

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["schema_version"], 14)
	assert_eq(upgraded["meta_progression"]["passive_nodes"], [])
	assert_eq(upgraded["meta_progression"]["total_kill_count"], 7, "der Rest bleibt")
	assert_eq(SaveMigration.upgrade(upgraded), upgraded, "idempotent")


func test_a_passive_node_that_is_not_a_text_is_rejected() -> void:
	assert_rejected(
		read_structure(
			_document_with({"total_kill_count": 5, "invested_points": {}, "passive_nodes": [3]})
		),
		ErrorCodes.SAVE_INVALID_META_PROGRESSION,
		"passive_nodes"
	)
