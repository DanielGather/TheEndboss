extends SmithingPanelTestCase

# Neu, ohne TS-Vorlage: die Meldung unter dem Herstellen-Knopf je Fehlercode. In TheIdle zeigt
# `RecipeDetail.tsx` die Meldung von `planSmithingCraft` neben dem Knopf (`craftPlan.message`);
# hier liest das Panel den Grund über `GameState.check_smithing_recipe` und das Detail zeigt ihn
# unter dem Knopf. Die Texte stammen aus der Domain (`plan_smithing_craft`), 1:1 wie in der
# Referenz. Reihenfolge der Gründe wie dort: Rezept, Level, Material, Platz im Lager.
#
# Erwartete Texte aus `smithingCraft.ts`: "Benötigt Schmiede-Level N", "Nicht genug Material",
# "Das Lager ist voll". Alle echten Rezepte sind Level 1 (`smithingRecipes.config.ts`), das Level
# prüft deshalb ein Test mit dem kleinen Inhalt aus `ContentFixture` (Rezept auf Level 2).


func test_missing_material_shows_the_message_under_the_button() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))

	choose(panel, "craft_iron_hat")

	assert_true(craft_button_of(panel).disabled)
	assert_eq(blocked_text_of(panel), "Nicht genug Material")
	assert_true((detail_of(panel).get_node("%BlockedLabel") as Label).visible)


func test_a_full_storage_shows_the_message_under_the_button() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_full_storage({"ingot_copper": 3}))

	choose(panel, "craft_iron_hat")

	assert_true(craft_button_of(panel).disabled)
	assert_eq(blocked_text_of(panel), "Das Lager ist voll")


func test_a_missing_level_shows_the_message_under_the_button_and_a_red_level() -> void:
	var panel := build_panel()
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].required_level = 2
	GameState.setup(content, SaveService)
	start_game_with(
		SaveFixture.with_materials(SaveData.create_new(content), {"ingot_copper": 3}, content)
	)

	choose(panel, "craft_iron_hat")

	assert_true(craft_button_of(panel).disabled)
	assert_eq(blocked_text_of(panel), "Benötigt Schmiede-Level 2")
	assert_eq(detail_header_text(panel, "LevelLabel"), "Schmiede-Level 2")
	var level_label := detail_of(panel).get_node("%Header").get_node("%LevelLabel") as Label
	assert_eq(level_label.theme_type_variation, &"DangerLabel")


func test_the_level_comes_before_the_material() -> void:
	# Beides fehlt: Wie in der Referenz wird zuerst das Level genannt.
	var panel := build_panel()
	var content := ContentFixture.build_content()
	content.smithing_recipes[0].required_level = 2
	GameState.setup(content, SaveService)
	start_game_with(SaveData.create_new(content))

	choose(panel, "craft_iron_hat")

	assert_eq(blocked_text_of(panel), "Benötigt Schmiede-Level 2")


func test_the_material_comes_before_the_full_storage() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_full_storage({}))

	choose(panel, "craft_iron_hat")

	assert_eq(blocked_text_of(panel), "Nicht genug Material")


func test_a_craftable_recipe_has_no_message() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 3}))

	choose(panel, "craft_iron_hat")

	assert_false(craft_button_of(panel).disabled)
	assert_false((detail_of(panel).get_node("%BlockedLabel") as Label).visible)


func test_the_message_changes_with_the_chosen_recipe() -> void:
	# 3 Barren reichen für den Hut (3), nicht für die Schultern (5).
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 3}))

	choose(panel, "craft_iron_hat")
	assert_false(craft_button_of(panel).disabled)
	choose(panel, "craft_iron_shoulders")

	assert_true(craft_button_of(panel).disabled)
	assert_eq(blocked_text_of(panel), "Nicht genug Material")
