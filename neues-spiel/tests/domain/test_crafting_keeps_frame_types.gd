extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 5, Etappe 1): Schmelzen gibt einen neuen
# Herstell-Zustand zurück; die gewürfelten Typen der Rahmen müssen darin bleiben, sonst schriebe
# `GameState` sie beim nächsten Herstellen leer. Kupferbarren aus 10 Erz. Ebenso
# bleiben Fortschritt und Boss-Rekorde, an denen die Freischaltung der Rezepte hängt.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent


func _state(materials: Dictionary[String, int]) -> CraftingState:
	var types: Dictionary[String, String] = {"crafted-7": "krit"}
	return CraftingState.create(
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

	var result := SmeltingCraft.apply_smelting_craft(state, plan as SmeltingCraftPlan)

	assert_eq(result.state.frame_types.get("crafted-7", ""), "krit")
