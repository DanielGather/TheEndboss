extends SaveReaderTestCase

# Neu (PRD Berufungen und Passivbaum 4.1, Etappe 2): die Berufung im Spielstand (Schema 29) unter
# `meta_progression.vocation` (gewählte Berufung, vergebene Knoten). Punkte stehen nicht drin, sie
# kommen aus den Boss-Rekorden. Ein Spielstand der Version 28 beginnt ohne Berufung. Beide Resets im
# Profil leeren die Berufung (die Boss-Stufen beginnen dort wieder bei 0).


func _save_with_vocation() -> SaveData:
	var save_data := SaveFixture.rich_save()
	return save_data.with_meta_progression(
		save_data.meta_progression.with_vocation(
			VocationState.create(&"pyromant", PackedStringArray(["zuendfunke"]))
		)
	)


func test_a_new_document_has_no_vocation() -> void:
	# Die Schema-Version prüft seit Schema 30 `test_save_wider_passive_tree.gd`.
	assert_eq(
		SaveFixture.rich_document()["meta_progression"]["vocation"], {"vocation": "", "nodes": []}
	)


func test_a_vocation_goes_through_saving_and_loading() -> void:
	var document := _save_with_vocation().to_dict()

	var loaded := assert_loaded(read_document(SaveFixture.through_json(document)))

	assert_eq(loaded.meta_progression.vocation.vocation_id, &"pyromant")
	assert_eq(loaded.meta_progression.vocation.node_ids, PackedStringArray(["zuendfunke"]))
	assert_eq(loaded.to_dict(), document)


func test_a_version_28_document_loads_without_a_vocation() -> void:
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 28
	old_document["meta_progression"].erase("vocation")

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded["meta_progression"]["vocation"], {"vocation": "", "nodes": []})
	assert_false(loaded.meta_progression.vocation.has_vocation())


func test_the_upgrade_to_29_keeps_an_existing_vocation() -> void:
	var document := _save_with_vocation().to_dict()
	document["schema_version"] = 28

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["meta_progression"]["vocation"]["vocation"], "pyromant")


func test_a_vocation_of_the_wrong_form_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["vocation"] = {"vocation": "pyromant", "nodes": [7]}

	assert_rejected(read_structure(document), ErrorCodes.SAVE_INVALID_META_PROGRESSION, "vocation")


func test_more_kills_keep_the_vocation() -> void:
	var meta := _save_with_vocation().meta_progression

	assert_eq(meta.with_kill_count(500).vocation.vocation_id, &"pyromant")
	assert_eq(meta.with_passive_nodes(PackedStringArray()).vocation.vocation_id, &"pyromant")


func test_both_resets_clear_the_vocation_even_when_the_level_survives() -> void:
	var meta := _save_with_vocation().meta_progression
	var keeping := MetaProgressionResetConfig.new()
	keeping.level_survives_soft_reset = true
	keeping.level_survives_hard_reset = true

	assert_false(MetaProgressionReset.on_soft_reset(meta, keeping).vocation.has_vocation())
	assert_false(MetaProgressionReset.on_hard_reset(meta, keeping).vocation.has_vocation())
