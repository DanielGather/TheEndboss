extends GameStateTestCase

# PRD_Beute_Fortschrittskette 11.2: Die Level-up-Meldung der Schmiede nennt die neuen Rezepte (wie
# beim Juwelier), und ein Eisenteil entsteht wie jedes Rezept sofort. Die XP im Spielstand zählen
# über alle Level: smithing.tres braucht bis Level 10 zusammen 5794 XP (60 + 120 + 180 + 500 + 614 +
# 740 + 900 + 1080 + 1600). Kupferstiefel geben 30 XP (2 Kupferbarren), der Eisenhelm 48 XP (3
# Eisenbarren).


func _smith_at(level: int, xp: int, materials: Dictionary[String, int]) -> SaveData:
	var skills := SkillSet.create_initial().with_progress(
		Skills.SkillType.SMITHING, SkillProgress.create(level, xp)
	)
	return character_with_inventory(materials).with_skills(skills)


func test_the_level_up_to_10_names_the_iron_helmet() -> void:
	start_with(_smith_at(9, 5793, {"ingot_copper": 2} as Dictionary[String, int]))

	game_state.craft_smithing_recipe("craft_copper_boots")

	assert_eq(game_state.save_data.skills.smithing.level, 10)
	assert_eq(game_state.events[1].message, "smithing ist jetzt Level 10! Neu: Eisenhelm")


func test_a_level_up_without_a_new_recipe_names_nothing() -> void:
	start_with(_smith_at(1, 59, {"ingot_copper": 2} as Dictionary[String, int]))

	game_state.craft_smithing_recipe("craft_copper_boots")

	assert_eq(game_state.events[1].message, "smithing ist jetzt Level 2!")


func test_the_iron_helmet_is_crafted_from_iron_ingots_at_level_10() -> void:
	start_with(_smith_at(10, 5794, {"ingot_iron": 3} as Dictionary[String, int]))

	var outcome := game_state.craft_smithing_recipe("craft_iron_helmet")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.holdings.count_of("ingot_iron"), 0)
	assert_eq(game_state.save_data.skills.smithing.xp, 5794 + 48)
	var has_helmet := false
	for entry in game_state.save_data.storage_grid:
		has_helmet = has_helmet or entry.item_id == "iron_helmet"
	assert_true(has_helmet, "der Eisenhelm liegt im Lager")


func test_below_level_10_the_iron_helmet_is_locked() -> void:
	start_with(_smith_at(9, 5000, {"ingot_iron": 3} as Dictionary[String, int]))

	var outcome := game_state.craft_smithing_recipe("craft_iron_helmet")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SMITHING_LEVEL_TOO_LOW)
