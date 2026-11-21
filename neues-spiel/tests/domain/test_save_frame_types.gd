extends SaveReaderTestCase

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 5, Etappe 1): Die gewürfelten Typen der Rahmen
# stehen im Spielstand bei der Meta-Progression (Schema 21: Instanz-ID -> Typ-ID). Ein Dokument der
# Version 20 beginnt ohne Typen (alte Rahmen bekommen ihren festen Typ erst beim Lesen,
# `FrameTypeRoll.resolve`); beide Resets leeren sie mit dem Inventar.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func _save_with_types() -> SaveData:
	var save_data := SaveFixture.rich_save()
	var types: Dictionary[String, String] = {"crafted-0": "krit"}
	return save_data.with_meta_progression(save_data.meta_progression.with_frame_types(types))


func test_the_types_survive_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_types().to_dict())

	var loaded := assert_loaded(read_document(document))

	assert_eq(
		loaded.meta_progression.frame_types, {"crafted-0": "krit"} as Dictionary[String, String]
	)


func test_a_version_20_document_starts_without_types() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 20
	(document["meta_progression"] as Dictionary).erase("frame_types")

	var upgraded: Dictionary = SaveMigration.upgrade(document.duplicate(true))
	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.frame_types, {} as Dictionary[String, String])
	assert_eq(int(upgraded["schema_version"]), SaveData.SCHEMA_VERSION)
	assert_eq(SaveMigration.upgrade(upgraded.duplicate(true)), upgraded, "idempotent")


func test_a_type_that_is_no_text_is_rejected() -> void:
	var document := _save_with_types().to_dict()
	document["meta_progression"]["frame_types"] = {"crafted-0": 3}

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "frame_types")


func test_other_changes_keep_the_types() -> void:
	var state := _save_with_types().meta_progression

	assert_eq(state.with_kill_count(5).frame_types.get("crafted-0", ""), "krit")
	assert_eq(state.with_consumables({}).frame_types.get("crafted-0", ""), "krit")


func test_both_resets_empty_the_types() -> void:
	var config := MetaProgressionResetConfig.new()
	config.level_survives_soft_reset = true
	config.level_survives_hard_reset = true
	var state := _save_with_types().meta_progression

	assert_eq(MetaProgressionReset.on_soft_reset(state, config).frame_types.size(), 0)
	assert_eq(MetaProgressionReset.on_hard_reset(state, config).frame_types.size(), 0)
