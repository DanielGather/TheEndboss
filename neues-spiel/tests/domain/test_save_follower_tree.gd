extends SaveReaderTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.9, Etappe 7): Schema 32. Der äußere Ring hat den Cluster
# Gefolge mehr (der Weg zwischen Seelenhunger und Opfergabe führt jetzt durch ihn); ein Spielstand
# der Version 31 beginnt mit leerem Baum (alle Punkte frei). Relikte in den Fassungen, Berufung,
# Meisterschaften, Level und Kills bleiben.


func _version_31_document() -> Dictionary:
	var save_data := SaveFixture.rich_save()
	var relics := RelicHoldings.create_empty().with_sockets(
		"tree:festung_schutzwall",
		[MintedRelic.create("glutsplitter", PackedFloat32Array([0.7]))] as Array[MintedRelic]
	)
	var meta := (
		save_data
		. meta_progression
		. with_relics(relics)
		. with_passive_nodes(PackedStringArray(["way:start:glut:0", "way:start:glut:1"]))
		. with_vocation(VocationState.create(&"seelenrufer", PackedStringArray(["seelenband"])))
		. with_passive_specializations({"angriff": "wuchtwurf"})
	)
	var document := save_data.with_meta_progression(meta).to_dict()
	document["schema_version"] = 31
	return document


func test_the_schema_has_the_follower_tree_since_version_32() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 32)
	assert_eq(SaveFixture.rich_document()["schema_version"], SaveData.SCHEMA_VERSION)


func test_a_version_31_document_loads_with_every_point_free() -> void:
	var old_document := _version_31_document()

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded["meta_progression"]["passive_nodes"], [])
	assert_eq(loaded.meta_progression.passive_node_ids, PackedStringArray())


func test_relics_vocation_specializations_and_kills_stay() -> void:
	var loaded := assert_loaded(read_document(SaveFixture.through_json(_version_31_document())))

	var sockets := loaded.meta_progression.relics.get_sockets("tree:festung_schutzwall")
	assert_eq(sockets.size(), 1)
	assert_eq(sockets[0].relic_id, "glutsplitter")
	assert_eq(loaded.meta_progression.vocation.vocation_id, &"seelenrufer")
	assert_eq(
		loaded.meta_progression.passive_specializations,
		{"angriff": "wuchtwurf"} as Dictionary[String, String]
	)
	assert_eq(
		loaded.meta_progression.total_kill_count,
		SaveFixture.rich_save().meta_progression.total_kill_count
	)


func test_the_upgrade_to_32_leaves_the_old_document_alone() -> void:
	var old_document := _version_31_document()

	SaveMigration.upgrade(old_document)

	assert_eq(old_document["schema_version"], 31)
	assert_eq(old_document["meta_progression"]["passive_nodes"].size(), 2)


func test_a_current_document_keeps_its_tree() -> void:
	var document := SaveFixture.rich_document()

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(
		upgraded["meta_progression"]["passive_nodes"], document["meta_progression"]["passive_nodes"]
	)
