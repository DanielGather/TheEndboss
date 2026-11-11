extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (Beschluss 7): `SaveData.from_dict` prüft das gelesene Dokument gegen den
# Inhalt (`SaveContentCheck`). Die Codes stammen aus `validatePatch` in save-character (TheIdle), wo
# die Bedeutung gleich ist: SAVE_UNKNOWN_ITEM, SAVE_INVALID_SKILL und aus
# `findItemUpgradesPatchViolation`: SAVE_INVALID_ITEM_UPGRADES, SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE,
# SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH. Der Server prüfte dort einen Patch gegen den gespeicherten Stand
# (nichts sinkt), hier prüft das Laden die Datei für sich allein. Diese Datei: Skills,
# Upgrade-Stufen. Container: test_save_data_containers.gd, Instanz-IDs: test_save_data_grids.gd.
#
# Die Tests nutzen den echten Inhalt (Schmelzen und Schmieden: Höchstlevel 20; iron_hat: 3
# Upgrade-Stufen).
#
# Das alte Mengen-Inventar (und seine Prüfungen: negative Menge, 16-Slot-Deckel) gibt es seit
# Schema 7 nicht mehr; Material steht als Stapel in den Containern, das prüft
# test_save_data_containers.gd.

# Skills


func test_a_skill_level_above_the_maximum_of_the_skill_config_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smelting"]["level"] = 21

	var outcome := read_document(document)

	assert_rejected(outcome, ErrorCodes.SAVE_INVALID_SKILL, "skills.smelting")
	assert_string_contains(outcome.message, "20")


func test_a_skill_level_at_the_maximum_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["skills"]["smithing"]["level"] = 20

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.skills.smithing.level, 20)


func test_the_maximum_level_comes_from_each_skills_own_config() -> void:
	# Im Fixture-Inhalt haben beide Skills Höchstlevel 3.
	var content := ContentFixture.build_content()
	content.smithing_skill = ContentFixture.build_skill(5, [10, 20, 30, 40])
	var document := SaveData.create_new(content).to_dict()
	document["skills"]["smelting"]["level"] = 4
	document["skills"]["smithing"]["level"] = 5

	var outcome := read_document(document, content)

	assert_rejected(outcome, ErrorCodes.SAVE_INVALID_SKILL, "skills.smelting")


# Unbekannte Items


func test_an_unknown_item_in_a_bag_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "does_not_exist"

	assert_rejected(read_document(document), ErrorCodes.SAVE_UNKNOWN_ITEM, "does_not_exist")


# Upgrade-Stufen


func test_a_negative_upgrade_level_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-0"] = -1

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_ITEM_UPGRADES, "crafted-0")


func test_an_upgrade_for_an_instance_that_is_in_no_grid_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-1000"] = 1

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE, "crafted-1000"
	)


func test_an_upgrade_level_above_the_highest_step_of_the_item_is_rejected() -> void:
	# iron_hat hat drei Schritte (item_upgrade_config.tres).
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-0"] = 4

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH, "crafted-0"
	)


func test_an_upgrade_level_at_the_highest_step_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-0"] = 3

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.item_upgrades["crafted-0"], 3)


func test_an_upgrade_level_of_0_for_an_existing_instance_is_accepted() -> void:
	var document := SaveFixture.rich_document()
	document["item_upgrades"]["crafted-1"] = 0

	assert_loaded(read_document(document))


func test_an_item_that_cannot_be_upgraded_accepts_no_level_above_0() -> void:
	# `steps = []` heißt "nicht verbesserbar": höchste Stufe 0.
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps = [] as Array[ItemUpgradeStepDef]
	var document := SaveData.create_new(content).to_dict()
	document["item_upgrades"] = {"starter-0-iron_hat": 1}

	assert_rejected(
		read_document(document, content),
		ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH,
		"starter-0-iron_hat"
	)


func test_an_upgrade_for_an_instance_in_the_storage_is_accepted() -> void:
	# boss-loot-0 liegt im Lager (SaveFixture.rich_save).
	var save_data := assert_loaded(read_document(SaveFixture.rich_document()))

	assert_eq(save_data.item_upgrades["boss-loot-0"], 1)
