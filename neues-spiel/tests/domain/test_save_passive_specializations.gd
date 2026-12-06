extends SaveReaderTestCase

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): Schema 31. Die gewählten Meisterschaften stehen
# unter `meta_progression.passive_specializations` (Thema -> Meisterschaft).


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


func test_choices_of_the_wrong_form_are_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["passive_specializations"] = {"angriff": 3}

	assert_false(read_structure(document).is_ok, "keine Zahl als Wahl")


func test_other_changes_keep_the_choices() -> void:
	var meta := _save_with_choices().meta_progression

	assert_eq(meta.with_kill_count(500).passive_specializations["angriff"], "wuchtwurf")
	assert_eq(meta.with_passive_nodes(PackedStringArray()).passive_specializations.size(), 1)
	assert_eq(meta.with_vocation(VocationState.create_empty()).passive_specializations.size(), 1)
