extends GutTest

# Neu (die Referenz hat keine Tests zu DungeonResultScreen.tsx): "Geschafft!" oder "Niederlage",
# Dauer (m:ss), Level, Kills, Schaden, die Beute mit Symbol, Menge und Namen in der Reihenfolge der
# Items, "Keine Beute eingesammelt.", "Wiederholen" und "Zurück" als Wünsche.

const ResultScreenScene = preload("res://src/features/dungeon/ui/dungeon_result_screen.tscn")
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _game_content: GameContent


func before_each() -> void:
	_game_content = load(GAME_CONTENT_PATH) as GameContent
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach dem Zeigen.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _build_screen() -> DungeonResultScreen:
	var screen := ResultScreenScene.instantiate() as DungeonResultScreen
	add_child_autofree(screen)
	return screen


func _result(ending: DungeonRun.Ending, loot: Dictionary[String, int]) -> DungeonRunResult:
	return DungeonRunResult.create(ending, 125.7, 4, 37, 1234.6, loot)


func _text(screen: DungeonResultScreen, label_name: String) -> String:
	return (screen.get_node("%" + label_name) as Label).text


func test_a_completed_run_is_a_victory() -> void:
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.COMPLETED, {}), _game_content)

	assert_true(screen.visible)
	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Geschafft!")


func test_a_death_is_a_defeat() -> void:
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.DIED, {}), _game_content)

	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Niederlage")


func test_the_numbers_of_the_run() -> void:
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.DIED, {}), _game_content)

	assert_eq(_text(screen, "DurationLabel"), "Dauer überlebt: 2:05")
	assert_eq(_text(screen, "LevelLabel"), "Erreichtes Level: 4")
	assert_eq(_text(screen, "KillsLabel"), "Kills: 37")
	assert_eq(_text(screen, "DamageLabel"), "Schaden: 1.235")


func test_the_loot_shows_quantity_and_name_in_the_order_of_the_items() -> void:
	var screen := _build_screen()
	var loot: Dictionary[String, int] = {"ingot_copper": 1, "raw_ore_copper": 12}

	screen.show_result(_result(DungeonRun.Ending.COMPLETED, loot), _game_content)

	assert_eq(screen.get_loot_texts(), ["12× Kupfererz", "1× Kupferbarren"] as Array[String])
	assert_false(screen.get_node("%NoLootLabel").visible)


func test_every_loot_row_has_the_icon_of_its_item() -> void:
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.DIED, {"raw_ore_copper": 2}), _game_content)

	var icons := screen.get_node("%LootList").find_children("*", "ItemIcon", true, false)
	assert_eq(icons.size(), 1)
	assert_eq((icons[0] as ItemIcon).icon_size_px, screen.ui_config.loot_icon_size_px)


func test_without_loot_the_screen_says_so() -> void:
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.DIED, {}), _game_content)

	assert_eq(screen.get_loot_texts(), [] as Array[String])
	assert_true(screen.get_node("%NoLootLabel").visible)
	assert_eq(_text(screen, "NoLootLabel"), "Keine Beute eingesammelt.")


func test_an_unknown_item_is_shown_by_its_id() -> void:
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.DIED, {"no_such_item": 3}), _game_content)

	assert_eq(screen.get_loot_texts(), ["3× no_such_item"] as Array[String])


func test_showing_a_second_result_replaces_the_loot() -> void:
	var screen := _build_screen()
	screen.show_result(_result(DungeonRun.Ending.DIED, {"raw_ore_copper": 2}), _game_content)

	screen.show_result(_result(DungeonRun.Ending.DIED, {"ingot_copper": 1}), _game_content)

	assert_eq(screen.get_loot_texts(), ["1× Kupferbarren"] as Array[String])


func test_the_buttons_report_the_wishes_and_retry_has_the_focus() -> void:
	var screen := _build_screen()
	screen.show_result(_result(DungeonRun.Ending.DIED, {}), _game_content)
	watch_signals(screen)

	assert_true((screen.get_node("%RetryButton") as Button).has_focus())
	(screen.get_node("%RetryButton") as Button).pressed.emit()
	(screen.get_node("%BackButton") as Button).pressed.emit()

	assert_signal_emit_count(screen, "retry_requested", 1)
	assert_signal_emit_count(screen, "back_requested", 1)


func test_the_numbers_count_up_from_zero() -> void:
	# PRD UI-Überarbeitung 5.7 (Etappe 11): Ergebnis-Bildschirme mit hochzählenden Zahlen.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	var screen := _build_screen()

	screen.show_result(_result(DungeonRun.Ending.DIED, {}), _game_content)

	assert_eq(_text(screen, "KillsLabel"), "Kills: 0")
	assert_eq(_text(screen, "DurationLabel"), "Dauer überlebt: 0:00")
	await wait_seconds(InterfaceService.get_motion().count_up_duration_s + 0.1)
	assert_eq(_text(screen, "KillsLabel"), "Kills: 37")
	assert_eq(_text(screen, "DamageLabel"), "Schaden: 1.235")
	assert_eq(_text(screen, "DurationLabel"), "Dauer überlebt: 2:05")
