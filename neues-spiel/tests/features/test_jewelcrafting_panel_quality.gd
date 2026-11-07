extends UiStateTestCase

# Neu, ohne TS-Vorlage (Wunsch von Daniel, Etappe 4): Nach dem Herstellen nennt die Meldung im
# Juwelier-Fenster die gewürfelte Qualität, in der Farbe der Stufe: "Kupferring (Meisterwerk)
# hergestellt, +10 XP." Bei einem Kunstwerk kommt der Effekt dazu. Normal und Rahmen behalten die
# bisherige Meldung. (Der große Herstell-Moment mit Pop-up folgt in Etappe 5.)

const JewelcraftingPanelScene = preload("res://src/features/jewelcrafting/jewelcrafting_panel.tscn")
const TIER := ItemQuality.Tier


func _build_panel() -> JewelcraftingPanel:
	return add_child_autofree(JewelcraftingPanelScene.instantiate()) as JewelcraftingPanel


func _craft_as_player(panel: JewelcraftingPanel, recipe_id: String) -> void:
	for child in (panel.get_node("%RecipeList") as RecipeList).get_children():
		if child is RecipeListEntry and (child as RecipeListEntry).get_recipe_id() == recipe_id:
			((child as RecipeListEntry).get_node("%Frame") as Button).pressed.emit()
	((panel.get_node("%Detail") as Node).get_node("%CraftButton") as Button).pressed.emit()


func _feedback(panel: JewelcraftingPanel) -> Label:
	return (panel.get_node("%Detail") as Node).get_node("%FeedbackLabel") as Label


func test_a_masterwork_ring_is_announced_with_its_quality_and_color() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	GameState.debug_force_next_quality(TIER.MASTERWORK, "")

	_craft_as_player(panel, "craft_copper_ring")

	assert_eq(_feedback(panel).text, "Kupferring (Meisterwerk) hergestellt, +10 XP.")
	assert_eq(_feedback(panel).get_theme_color(&"font_color"), Color("9b6bff"))
	assert_true(_feedback(panel).visible)


func test_every_tier_is_announced_in_its_color() -> void:
	var expected: Dictionary[ItemQuality.Tier, Array] = {
		TIER.GOOD: ["Gut", "5fd35f"], TIER.FINE: ["Erlesen", "4fa3ff"]
	}
	for tier in expected:
		var panel := _build_panel()
		start_game_with(new_character_with_inventory({"ingot_copper": 2}))
		GameState.debug_force_next_quality(tier, "")

		_craft_as_player(panel, "craft_copper_ring")

		assert_eq(_feedback(panel).text, "Kupferring (%s) hergestellt, +10 XP." % expected[tier][0])
		assert_eq(_feedback(panel).get_theme_color(&"font_color"), Color(expected[tier][1]))


func test_an_artwork_is_announced_with_its_effect() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	GameState.debug_force_next_quality(TIER.ARTWORK, "crit_ember")

	_craft_as_player(panel, "craft_copper_ring")

	assert_eq(
		_feedback(panel).text, "Kupferring (Kunstwerk) hergestellt, +10 XP. Effekt: Krit-Glut."
	)
	assert_eq(_feedback(panel).get_theme_color(&"font_color"), Color("ffc23d"))


func test_a_normal_ring_keeps_the_plain_message_and_the_accent_color() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	GameState.debug_force_next_quality(TIER.NORMAL, "")

	_craft_as_player(panel, "craft_copper_ring")

	assert_eq(_feedback(panel).text, "Kupferring hergestellt, +10 XP.")
	assert_false(_feedback(panel).has_theme_color_override(&"font_color"))


func test_a_frame_keeps_the_plain_message() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 10}))
	GameState.debug_force_next_quality(TIER.ARTWORK, "twin_fire")

	_craft_as_player(panel, "craft_copper_setting_frame")

	assert_eq(_feedback(panel).text, "Fassung hergestellt, +25 XP.")


func test_a_colored_message_loses_its_color_with_the_next_error_message() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({"ingot_copper": 2}))
	GameState.debug_force_next_quality(TIER.MASTERWORK, "")
	_craft_as_player(panel, "craft_copper_ring")

	_craft_as_player(panel, "craft_copper_ring")

	assert_false(_feedback(panel).has_theme_color_override(&"font_color"))
	assert_eq(_feedback(panel).text, "Nicht genug Material")
