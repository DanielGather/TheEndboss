extends SaveReaderTestCase

# Neu (PRD Berufungen und Passivbaum 5.8, Etappe 5): Schema 30. Der äußere Ring hat sieben Cluster
# mehr; ein Spielstand der Version 29 beginnt mit leerem Baum (alle Punkte frei). Relikte in den
# Fassungen bleiben, wo sie sind, und wirken wieder, sobald die Fassung vergeben ist. Berufung,
# Level und Kills bleiben.


func _version_29_document() -> Dictionary:
	var save_data := SaveFixture.rich_save()
	var relics := RelicHoldings.create_empty().with_sockets(
		"tree:fokus_sammler",
		[MintedRelic.create("glutsplitter", PackedFloat32Array([0.7]))] as Array[MintedRelic]
	)
	var meta := (
		save_data
		. meta_progression
		. with_relics(relics)
		. with_passive_nodes(PackedStringArray(["way:start:glut:0", "way:start:glut:1"]))
		. with_vocation(VocationState.create(&"pyromant", PackedStringArray(["zuendfunke"])))
	)
	var document := save_data.with_meta_progression(meta).to_dict()
	document["schema_version"] = 29
	return document


func test_the_schema_is_version_30() -> void:
	assert_eq(SaveData.SCHEMA_VERSION, 30)
	assert_eq(SaveFixture.rich_document()["schema_version"], 30)


func test_a_version_29_document_loads_with_every_point_free() -> void:
	var old_document := _version_29_document()

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))

	assert_eq(upgraded["schema_version"], 30)
	assert_eq(upgraded["meta_progression"]["passive_nodes"], [])
	assert_eq(loaded.meta_progression.passive_node_ids, PackedStringArray())


func test_the_relics_in_the_sockets_and_the_vocation_stay() -> void:
	var loaded := assert_loaded(read_document(SaveFixture.through_json(_version_29_document())))

	var sockets := loaded.meta_progression.relics.get_sockets("tree:fokus_sammler")
	assert_eq(sockets.size(), 1)
	assert_eq(sockets[0].relic_id, "glutsplitter")
	assert_eq(loaded.meta_progression.vocation.vocation_id, &"pyromant")
	assert_eq(
		loaded.meta_progression.total_kill_count,
		SaveFixture.rich_save().meta_progression.total_kill_count
	)


func test_the_upgrade_to_30_leaves_the_old_document_alone() -> void:
	var old_document := _version_29_document()

	SaveMigration.upgrade(old_document)

	assert_eq(old_document["schema_version"], 29)
	assert_eq(old_document["meta_progression"]["passive_nodes"].size(), 2)
