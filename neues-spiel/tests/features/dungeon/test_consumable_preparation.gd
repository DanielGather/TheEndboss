extends DungeonWorldTestCase

# PRD_Verbrauchsgueter_Verbannen 6 und 7: In der Dungeon-Auswahl setzt man Verbrauchsgüter ein
# (begrenzt durch Bestand und `max_per_run`); verbraucht wird erst beim Betreten. In der Welt geben
# Würfelmarken mehr Rerolls, Bannsiegel Verbannungen, und der Startfunke öffnet vor dem ersten
# Gegner ein Level-up und hebt das Level.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")


func before_each() -> void:
	super.before_each()
	without_waves()
	ConsumablePreparation._remembered = {}


func after_each() -> void:
	DungeonWorld.start_consumables = {}
	super.after_each()


func _start_with_stock(stock: Dictionary[String, int]) -> void:
	var meta := SaveData.create_new(game_content).meta_progression.with_consumables(stock)
	start_game_with(SaveData.create_new(game_content).with_meta_progression(meta))


func _preparation(panel: DungeonPanel) -> ConsumablePreparation:
	return panel.get_detail_window().get_preparation()


func test_without_stock_the_preparation_points_to_chests() -> void:
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel

	var preparation := _preparation(panel)

	assert_true((preparation.get_node("%EmptyLabel") as Label).visible)
	assert_eq(preparation.get_row_texts(), [] as Array[String])


func test_the_choice_is_limited_by_stock_and_max_per_run() -> void:
	_start_with_stock({"wuerfelmarke": 2, "startfunke": 4} as Dictionary[String, int])
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel
	var preparation := _preparation(panel)

	for press in 5:
		preparation.change("wuerfelmarke", 1)
		preparation.change("startfunke", 1)

	assert_eq(
		preparation.get_row_texts(), ["Würfelmarke 2 / 2", "Startfunke 1 / 4"] as Array[String]
	)


func test_entering_consumes_and_hands_them_to_the_world() -> void:
	_start_with_stock({"bannsiegel": 3} as Dictionary[String, int])
	var panel := add_child_autofree(PanelScene.instantiate()) as DungeonPanel
	_preparation(panel).change("bannsiegel", 1)
	_preparation(panel).change("bannsiegel", 1)

	panel.get_detail_window().get_bar().enter_requested.emit(
		game_content.dungeon.get_first_dungeon(), 1
	)

	assert_eq(GameState.get_consumable_stock(), {"bannsiegel": 1} as Dictionary[String, int])
	assert_eq(DungeonWorld.start_consumables, {"bannsiegel": 2} as Dictionary[String, int])


func test_dice_tokens_and_seals_reach_the_level_up() -> void:
	DungeonWorld.start_consumables = {"wuerfelmarke": 2, "bannsiegel": 1}
	var world := build_world()

	var upgrades := world.get_run().get_leveling().get_upgrades()

	assert_eq([upgrades.extra_rerolls, upgrades.extra_banishes], [2, 1])
	assert_eq(DungeonWorld.start_consumables, {} as Dictionary[String, int], "nur einmal")


func test_a_found_consumable_is_booked_with_a_one_time_hint() -> void:
	var world := build_world()
	world.get_run().collect_loot("startfunke", 1)

	give_up(world)

	assert_eq(GameState.get_consumable_stock(), {"startfunke": 1} as Dictionary[String, int])
	var screen := world.get_node("%ResultScreen") as DungeonResultScreen
	assert_string_contains(screen.get_loot_hint(), "Setze es vor dem nächsten Lauf")
	assert_eq(screen.get_loot_texts(), ["1× Startfunke"] as Array[String])


func test_the_start_spark_opens_a_level_up_and_raises_the_level() -> void:
	DungeonWorld.start_consumables = {"startfunke": 1}
	var world := build_world()

	assert_eq(world.get_run().get_leveling().get_level(), 2)
	assert_false(world.get_offered_choices().is_empty(), "vor dem ersten Gegner")
	assert_eq(world.get_horde().get_alive_count(), 0)
