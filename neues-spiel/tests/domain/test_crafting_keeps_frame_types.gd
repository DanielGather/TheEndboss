extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 5, Etappe 1): Schmelzen und Schmieden geben
# einen neuen Herstell-Zustand zurück; die gewürfelten Typen der Rahmen müssen darin bleiben, sonst
# schriebe `GameState` sie beim nächsten Herstellen leer. Kupferbarren aus 10 Erz (Level 1),
# Eisenhelm aus 3 Kupferbarren (Level 1).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _state(materials: Dictionary[String, int]) -> CraftingState:
	var types: Dictionary[String, String] = {"crafted-7": "krit"}
	return CraftingState.create(
		SkillSet.create_initial(),
		SaveFixture.holdings_with(materials, _game_content),
		AccountStats.create_empty(),
		{},
		{},
		{},
		types
	)


func test_smelting_keeps_the_frame_types() -> void:
	var state := _state({"raw_ore_copper": 10})
	var plan := SmeltingCraft.plan_smelting_craft(state, "smelt_ingot_copper", _game_content)

	var result := SmeltingCraft.apply_smelting_craft(
		state, plan as SmeltingCraftPlan, _game_content
	)

	assert_eq(result.state.frame_types.get("crafted-7", ""), "krit")


func test_smithing_keeps_the_frame_types() -> void:
	var state := _state({"ingot_copper": 3})
	var plan := SmithingCraft.plan_smithing_craft(state, "craft_iron_hat", _game_content)

	var result := SmithingCraft.apply_smithing_craft(
		state, plan as SmithingCraftPlan, _game_content
	)

	assert_eq(result.state.frame_types.get("crafted-7", ""), "krit")
