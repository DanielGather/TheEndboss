extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (Beschluss 7): `SaveData.from_dict` prüft das gelesene Dokument gegen den
# Inhalt (`SaveContentCheck`). Die Codes stammen aus `validatePatch` in save-character (TheIdle), wo
# die Bedeutung gleich ist: SAVE_UNKNOWN_ITEM. Container: test_save_data_containers.gd,
# Instanz-IDs: test_save_data_grids.gd.
#
# Skills und Upgrade-Stufen stehen seit Schema 37 nicht mehr im Spielstand (PRD Item-Affixe 5);
# ihre Prüfungen (SAVE_INVALID_SKILL, SAVE_INVALID_ITEM_UPGRADES, ...) sind entfallen. Ein
# Dokument der Version 37, das eines der Felder noch trägt, hat ein unbekanntes Feld.
#
# Das alte Mengen-Inventar (und seine Prüfungen: negative Menge, 16-Slot-Deckel) gibt es seit
# Schema 7 nicht mehr; Material steht als Stapel in den Containern, das prüft
# test_save_data_containers.gd.

# Unbekannte Items


func test_an_unknown_item_in_a_bag_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "does_not_exist"

	assert_rejected(read_document(document), ErrorCodes.SAVE_UNKNOWN_ITEM, "does_not_exist")


# Entfallene Felder


func test_a_current_document_that_still_carries_a_removed_field_is_rejected() -> void:
	var removed_fields: Dictionary[String, Variant] = {
		"skills": {"smelting": {"level": 1, "xp": 0}},
		"item_upgrades": {"boss-loot-0": 1},
		"quality_pity": {"jewelcrafting": 3},
	}
	for field_name in removed_fields:
		var document := SaveFixture.rich_document()
		document[field_name] = removed_fields[field_name]

		assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STRUCTURE, field_name)


func test_a_current_meta_progression_that_still_carries_refinements_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["item_refinements"] = {}

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_STRUCTURE, "item_refinements")
