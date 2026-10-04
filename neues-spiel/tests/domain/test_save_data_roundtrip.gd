extends SaveReaderTestCase

# Neu, ohne TS-Vorlage: `to_dict` und `from_dict` sind die zwei Richtungen der Dictionary-Grenze.
# Was geschrieben wird, muss gelesen wieder dasselbe sein, auch nach dem Weg durch JSON-Text (dort
# sind alle Zahlen `float`).

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func test_reading_what_was_written_gives_the_same_document() -> void:
	var original := SaveFixture.rich_save()

	var loaded := assert_loaded(SaveData.from_dict(original.to_dict(), _game_content))

	assert_eq(loaded.to_dict(), original.to_dict())


func test_the_roundtrip_through_json_text_gives_the_same_document() -> void:
	var original := SaveFixture.rich_save()
	var json_text := JSON.stringify(original.to_dict(), "\t", true, true)

	var loaded := assert_loaded(SaveData.from_dict(JSON.parse_string(json_text), _game_content))

	assert_eq(loaded.to_dict(), original.to_dict())


func test_a_damage_total_survives_json_with_full_precision() -> void:
	var document := SaveFixture.rich_document()
	document["account_stats"]["total_damage_dealt"] = 0.1 + 0.2
	var json_text := JSON.stringify(document, "", true, true)

	var loaded := assert_loaded(SaveData.from_dict(JSON.parse_string(json_text), _game_content))

	assert_eq(loaded.account_stats.total_damage_dealt, 0.1 + 0.2)


func test_a_new_character_survives_the_roundtrip() -> void:
	var new_character := SaveData.create_new(_game_content)
	var json_text := JSON.stringify(new_character.to_dict(), "\t", true, true)

	var loaded := assert_loaded(SaveData.from_dict(JSON.parse_string(json_text), _game_content))

	assert_eq(loaded.to_dict(), new_character.to_dict())
	assert_eq(loaded.storage_grid.size(), 3)


func test_a_loaded_save_is_not_a_new_character() -> void:
	var outcome := SaveData.from_dict(SaveFixture.rich_document(), _game_content)

	assert_true(outcome is LoadedSave)
	assert_false((outcome as LoadedSave).is_new_character)


func test_reading_does_not_change_the_document_it_was_given() -> void:
	var document := SaveFixture.rich_document()
	document["active_grid"][0]["column"] = 3
	var before := document.duplicate(true)

	SaveData.from_dict(document, _game_content)

	assert_eq(document, before)


func test_a_boss_record_and_the_claim_counter_survive_the_roundtrip() -> void:
	var loaded := assert_loaded(SaveData.from_dict(SaveFixture.rich_document(), _game_content))

	assert_eq(loaded.boss_records["warlock"].attempts, 5)
	assert_eq(loaded.boss_records["warlock"].wins, 2)
	assert_eq(loaded.boss_loot_claim_count, 1)


func test_the_rich_save_is_valid_for_the_real_content() -> void:
	# Hält die Fixture ehrlich: Würde sie nicht zum echten Inhalt passen, prüften alle Ablehnungs-
	# Tests, die von ihr ausgehen, etwas anderes als gedacht.
	var outcome := SaveData.from_dict(SaveFixture.rich_document(), _game_content)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
