extends SaveReaderTestCase

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): Schema 31. Die gewählten Meisterschaften stehen
# unter `meta_progression.passive_specializations` (Thema -> Meisterschaft). Ein Spielstand der
# Version 30 beginnt ohne Wahl; Baum, Berufung und Kills bleiben.


func _save_with_choices() -> SaveData:
	var save_data := SaveFixture.rich_save()
	return save_data.with_meta_progression(
		save_data.meta_progression.with_passive_specializations({"angriff": "wuchtwurf"})
	)


func test_the_schema_has_the_choices_since_version_31() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 31)
	assert_eq(SaveFixture.rich_document()["schema_version"], SaveData.SCHEMA_VERSION)


func test_a_new_document_has_no_choice() -> void:
	assert_eq(SaveFixture.rich_document()["meta_progression"]["passive_specializations"], {})


func test_the_choices_go_through_saving_and_loading() -> void:
	var document := _save_with_choices().to_dict()

	var loaded := assert_loaded(read_document(SaveFixture.through_json(document)))

	assert_eq(
		loaded.meta_progression.passive_specializations,
		{"angriff": "wuchtwurf"} as Dictionary[String, String]
	)
	assert_eq(loaded.to_dict(), document)


func test_a_version_30_document_loads_without_a_choice() -> void:
	var old_document := SaveFixture.rich_document()
	old_document["schema_version"] = 30
	old_document["meta_progression"].erase("passive_specializations")

	var upgraded: Dictionary = SaveMigration.upgrade(old_document)
	var loaded := assert_loaded(read_document(SaveFixture.through_json(old_document)))

	assert_eq(upgraded["schema_version"], SaveData.SCHEMA_VERSION)
	assert_eq(upgraded["meta_progression"]["passive_specializations"], {})
	assert_true(loaded.meta_progression.passive_specializations.is_empty())
	assert_eq(
		loaded.meta_progression.vocation.vocation_id,
		SaveFixture.rich_save().meta_progression.vocation.vocation_id,
		"die Berufung bleibt (den Baum setzt seit Schema 32 die Stufe zum Gefolge zurück)"
	)


func test_the_upgrade_to_31_keeps_existing_choices() -> void:
	var document := _save_with_choices().to_dict()
	document["schema_version"] = 30

	var upgraded: Dictionary = SaveMigration.upgrade(document)

	assert_eq(upgraded["meta_progression"]["passive_specializations"], {"angriff": "wuchtwurf"})


func test_choices_of_the_wrong_form_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["passive_specializations"] = {"angriff": 3}

	assert_false(read_structure(document).is_ok, "keine Zahl als Wahl")


func test_other_changes_keep_the_choices() -> void:
	var meta := _save_with_choices().meta_progression

	assert_eq(meta.with_kill_count(500).passive_specializations["angriff"], "wuchtwurf")
	assert_eq(meta.with_passive_nodes(PackedStringArray()).passive_specializations.size(), 1)
	assert_eq(meta.with_vocation(VocationState.create_empty()).passive_specializations.size(), 1)
