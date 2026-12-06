extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (Beschluss 7): `SaveData.from_dict` prüft das gelesene Dokument gegen den
# Inhalt (`SaveContentCheck`). Die Codes stammen aus `validatePatch` in save-character (TheIdle), wo
# die Bedeutung gleich ist: SAVE_UNKNOWN_ITEM, SAVE_INVALID_SKILL und aus
# `findItemUpgradesPatchViolation`: SAVE_INVALID_ITEM_UPGRADES, SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE,
# SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH. Der Server prüfte dort einen Patch gegen den gespeicherten Stand
# (nichts sinkt), hier prüft das Laden die Datei für sich allein. Diese Datei: Skills,
# Upgrade-Stufen. Container: test_save_data_containers.gd, Instanz-IDs: test_save_data_grids.gd.
#
# Die Tests nutzen den echten Inhalt (Schmelzen und Schmieden: Höchstlevel 20; gear_head: 3
# Upgrade-Stufen).
#
# Das alte Mengen-Inventar (und seine Prüfungen: negative Menge, 16-Slot-Deckel) gibt es seit
# Schema 7 nicht mehr; Material steht als Stapel in den Containern, das prüft
# test_save_data_containers.gd.

# Skills


func test_a_stored_skill_level_of_any_height_still_loads_and_is_written_back() -> void:
	# Die Stationen haben kein Level mehr (Daniel, 06.12.2026), es gibt kein Höchstlevel, gegen das
	# sich prüfen ließe. Das Feld bleibt im Spielstand (Schema 36), bis ein späterer Schritt es
	# entfernt: Ein alter Stand lädt und schreibt seine Werte unverändert zurück.
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"] = {"level": 21, "xp": 99999}
	document["skills"]["smithing"]["level"] = 20

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.skills.smelting.level, 21)
	assert_eq(save_data.skills.smelting.xp, 99999)
	assert_eq(save_data.skills.smithing.level, 20)
	assert_eq(save_data.to_dict()["skills"], document["skills"])


# Unbekannte Items


func test_an_unknown_item_in_a_bag_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "does_not_exist"

	assert_rejected(read_document(document), ErrorCodes.SAVE_UNKNOWN_ITEM, "does_not_exist")


# Upgrade-Stufen


func test_a_negative_upgrade_level_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["boss-loot-0"] = -1

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_ITEM_UPGRADES, "boss-loot-0")


func test_an_upgrade_for_an_instance_that_is_in_no_grid_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-1000"] = 1

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE, "crafted-1000"
	)


func test_an_upgrade_level_above_the_highest_step_of_the_item_is_rejected() -> void:
	# warlock_ring hat drei Schritte (item_upgrade_config.tres).
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["boss-loot-0"] = 4

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH, "boss-loot-0"
	)


func test_an_upgrade_level_at_the_highest_step_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["boss-loot-0"] = 3

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.item_upgrades["boss-loot-0"], 3)


func test_an_upgrade_level_of_0_for_an_existing_instance_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-1"] = 0

	assert_loaded(read_document(document))


func test_an_item_that_cannot_be_upgraded_accepts_no_level_above_0() -> void:
	# `steps = []` heißt "nicht verbesserbar": höchste Stufe 0.
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps = [] as Array[ItemUpgradeStepDef]
	var document := SaveData.create_new(content).to_dict()
	document["item_upgrades"] = {"starter-0-gear_head": 1}

	assert_rejected(
		read_document(document, content),
		ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH,
		"starter-0-gear_head"
	)


func test_an_upgrade_for_an_instance_in_the_storage_is_accepted() -> void:
	# boss-loot-0 liegt im Lager (SaveFixture.rich_save).
	var save_data := assert_loaded(read_document(SaveFixture.rich_document()))

	assert_eq(save_data.item_upgrades["boss-loot-0"], 1)
