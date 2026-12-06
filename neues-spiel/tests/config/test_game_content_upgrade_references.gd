extends GutTest

# Portiert aus itemUpgrades.config.test.ts (TheIdle), 5 Tests, die die Item-Liste brauchen und
# deshalb bei `GameContent` stehen (Regel 4: die Config selbst prüft sich in
# test_item_upgrade_config.gd):
# - "accepts the real config as shipped"
# - "rejects an item that is not an equipment item"
# - "rejects an unknown item" (dieselbe Meldung wie "kein Ausrüstungs-Item", wie in der Referenz)
# - "rejects a cost with an unknown item"
# - "rejects an equipment item that has no entry at all"
# Die Fälle ohne Tests der Referenz stehen am Ende.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


func _upgrade_def(item_id: String) -> ItemUpgradeDef:
	var upgrade_def := ItemUpgradeDef.new()
	upgrade_def.item_id = item_id
	return upgrade_def


func test_the_real_config_is_accepted_as_shipped() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content)
	if content == null:
		return

	assert_not_null(content.item_upgrade_config)
	assert_eq(content.validate(), [] as Array[String])


func test_an_upgrade_for_an_item_that_is_not_equipment_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades.append(_upgrade_def("ingot_copper"))

	var problems := content.validate()

	_assert_single_problem(problems, "kein Ausrüstungs-Item")
	assert_string_contains(problems[0], "ingot_copper")


func test_an_upgrade_for_an_unknown_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades.append(_upgrade_def("does_not_exist"))

	var problems := content.validate()

	_assert_single_problem(problems, "kein Ausrüstungs-Item")
	assert_string_contains(problems[0], "does_not_exist")


func test_a_cost_with_an_unknown_item_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps[0].cost = (
		[RecipeInput.create("does_not_exist", 1)] as Array[RecipeInput]
	)

	var problems := content.validate()

	_assert_single_problem(problems, "does_not_exist")
	assert_string_contains(problems[0], "iron_hat")
	assert_string_contains(problems[0], "Schritt 1")


func test_an_equipment_item_without_an_upgrade_entry_is_rejected() -> void:
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades.clear()

	var problems := content.validate()

	_assert_single_problem(problems, "Upgrade-Eintrag")
	assert_string_contains(problems[0], "iron_hat")


# Zusätze: Fälle ohne TS-Vorlage


func test_every_real_equipment_item_has_stats_and_an_upgrade_entry() -> void:
	# Ersetzt "jedes Ausrüstungs-Item hat Stats" (validateEquipmentConfig, Beschluss 3: Pflichtfeld)
	# und "jedes Ausrüstungs-Item hat einen Upgrade-Eintrag" (validateItemUpgradesConfig) auf dem
	# vollen Bestand: 5 Kupferteile, 10 Warlock-Teile und 8 Deathknight-Teile.
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content)
	if content == null:
		return

	var equipment_count := 0
	for content_item in content.items:
		if not content_item is GridEquipmentItemDef:
			continue
		equipment_count += 1
		var equipment := content_item as GridEquipmentItemDef
		assert_not_null(equipment.stats, "%s: Stats" % equipment.id)
		assert_not_null(
			content.item_upgrade_config.get_upgrade_def(equipment.id),
			"%s: Upgrade-Eintrag" % equipment.id
		)
	assert_eq(
		equipment_count,
		66,
		(
			"5 Kupfer- und 5 Eisenteile, 3 Schmuckstücke, 19 Rahmen, 10 Warlock-, 8 Deathknight-Teile, "
			+ "8 Stäbe, 8 neutrale Teile"
		)
	)


func test_an_equipment_item_that_is_not_upgradable_still_needs_an_entry() -> void:
	# `steps = []` ist der erlaubte Weg für "nicht verbesserbar", ein fehlender Eintrag nicht.
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps = [] as Array[ItemUpgradeStepDef]

	assert_eq(content.validate(), [] as Array[String])


func test_a_cost_item_may_be_any_known_item() -> void:
	var content := ContentFixture.build_content()
	content.item_upgrade_config.upgrades[0].steps[0].cost = (
		[RecipeInput.create("raw_ore_copper", 5)] as Array[RecipeInput]
	)

	assert_eq(content.validate(), [] as Array[String])
