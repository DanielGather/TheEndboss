extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3, Etappe 3): die Qualität im `GameState`. Der
# Juwelier stellt nur noch Rahmen her, und ein Rahmen bekommt nie eine Qualität. Mitleids-Zähler,
# erzwungene Qualität und das Würfeln der Verteilung sind mit dem Item-Umbau entfallen (PRD
# Item-Affixe 5).


func test_crafting_a_frame_stores_no_quality() -> void:
	start_with(character_with_inventory({"ingot_copper": 100}))
	game_state.quality_rng.seed = 123

	var outcome := game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.item_qualities, {})
	assert_eq(game_state.save_data.item_artwork_effects, {})
