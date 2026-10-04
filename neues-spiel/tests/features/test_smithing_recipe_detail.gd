extends SmithingDetailTestCase

# Portiert aus RecipeDetail.tsx (TheIdle, Schmiede), ohne TS-Test (die Referenz hat keinen dafür):
# die rechte Spalte der Schmiede mit Kopf (Name, Ausrüstungsart · Schmiede-Level, "Im Besitz"),
# den Werten des Ergebnis-Items (`ItemStatList`, "Keine Werte", wenn es keinen gibt), dem benötigten
# Material, der Belohnung und dem Herstellen-Knopf. Ist das Rezept nicht herstellbar, ist der Knopf
# aus und darunter steht die Meldung der Domain (`plan_smithing_craft`: `SMITHING_LEVEL_TOO_LOW`,
# `SMITHING_MISSING_MATERIALS`, `SMITHING_STORAGE_FULL`), die die Referenz als `craftPlan.message`
# neben den Knopf setzt. Der Baustein bekommt den Grund als `Outcome` und kennt den `GameState`
# nicht; das Panel führt die Aktion aus (Signal nach oben). Alle Texte stehen in `SmithingUiConfig`.
#
# Echte Rezepte aus `smithingRecipes.config.ts`, Werte aus `equipment.config.ts`:
# craft_iron_hat = 3 Kupferbarren, Level 1, 30 XP, Kupferhut (Kopf): 5 Leben und 0,05
# Lebensregeneration; craft_copper_gloves = 3 Kupferbarren, 25 XP, Kupferhandschuhe (Hände):
# 50 Leben.

# Kopf


func test_the_header_shows_name_slot_level_and_the_owned_pieces() -> void:
	_show("craft_iron_hat", {}, Outcome.success(), 2)

	assert_eq(_header_label("NameLabel").text, "Kupferhut")
	assert_true(_header_label("ExtraInfoLabel").visible)
	assert_eq(_header_label("ExtraInfoLabel").text, "Kopf · ")
	assert_eq(_header_label("LevelLabel").text, "Schmiede-Level 1")
	assert_eq(_header_label("OwnedLabel").text, "Im Besitz: 2")


func test_the_slot_follows_the_item() -> void:
	_show("craft_copper_gloves", {})

	assert_eq(_header_label("ExtraInfoLabel").text, "Hände · ")


func test_a_missing_level_turns_the_level_in_the_header_red() -> void:
	_show("craft_iron_hat", {}, Outcome.failure(ErrorCodes.SMITHING_LEVEL_TOO_LOW, "Benötigt"))

	assert_eq(_header_label("LevelLabel").theme_type_variation, &"DangerLabel")


func test_other_reasons_do_not_turn_the_level_red() -> void:
	for blocking_code: String in [
		ErrorCodes.SMITHING_MISSING_MATERIALS, ErrorCodes.SMITHING_STORAGE_FULL
	]:
		_show("craft_iron_hat", {}, Outcome.failure(blocking_code, "x"))

		assert_eq(_header_label("LevelLabel").theme_type_variation, &"DimLabel", blocking_code)


# Werte


func test_the_stats_of_the_result_come_from_the_config() -> void:
	_show("craft_iron_hat", {})

	assert_eq(_shown_stat_lines(), ["+5 Leben", "+0,05 Lebensregeneration/s"] as Array[String])
	assert_false(_label("NoStatsLabel").visible)


func test_the_stats_follow_the_chosen_recipe() -> void:
	_show("craft_iron_hat", {})
	_show("craft_copper_gloves", {})

	assert_eq(_shown_stat_lines(), ["+50 Leben"] as Array[String])


func test_an_item_without_a_stat_says_so() -> void:
	var content := ContentFixture.build_content()
	(content.get_item("iron_hat") as GridEquipmentItemDef).stats = StatBlock.new()

	_show("craft_iron_hat", {}, Outcome.success(), 0, content)

	assert_true(_label("NoStatsLabel").visible)
	assert_eq(_label("NoStatsLabel").text, "Keine Werte")
	assert_false(detail.get_node("%StatList").visible)


func test_the_headings_come_from_the_config_in_capitals() -> void:
	_show("craft_iron_hat", {})

	assert_eq(_label("StatsHeading").text, "WERTE")
	assert_eq(_label("MaterialsHeading").text, "MATERIALIEN")


# Material und Belohnung


func test_the_materials_show_available_over_needed() -> void:
	_show("craft_iron_hat", {"ingot_copper": 2})

	var materials := detail.get_node("%Materials") as RecipeMaterials
	assert_eq(materials.get_child_count(), 1)
	assert_eq((materials.get_child(0).get_node("%NameLabel") as Label).text, "Kupferbarren")
	assert_eq((materials.get_child(0).get_node("%AmountLabel") as Label).text, "2 / 3")


func test_the_reward_is_the_xp_of_the_recipe() -> void:
	_show("craft_copper_gloves", {})

	assert_eq(_label("RewardLabel").text, "Belohnung: +25 XP")
