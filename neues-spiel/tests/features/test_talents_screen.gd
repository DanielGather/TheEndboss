extends UiStateTestCase

# Neu (PRD Feuerball-Talentbaum 8.2): der Talente-Screen mit dem echten Feuerball-Baum (Rang 1 ab
# 200 Kills: Glutkraft +10 % Schaden oder Windfeuer +15 % Geschosstempo). Er liest nur den
# `GameState`; die Wahl geht über `GameState.choose_mastery_option`.

const TalentsScreenScene = preload("res://src/features/talents/talents_screen.tscn")
const FIREBALL: StringName = &"fireball"


func _with_fireball(kills: int, chosen: Array[int] = []) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		FIREBALL: AbilityMasteryProgress.create(FIREBALL, kills, chosen)
	}
	return SaveData.create_new(game_content).with_ability_mastery(mastery)


func _build_screen(is_debug_build: bool = false) -> TalentsScreen:
	var screen := TalentsScreenScene.instantiate() as TalentsScreen
	screen.is_debug_build = is_debug_build
	return add_child_autofree(screen) as TalentsScreen


func _dev_buttons(screen: TalentsScreen) -> Array[Node]:
	return screen.get_node("%DevRow").get_children()


func _text(screen: TalentsScreen, label_name: String) -> String:
	return (screen.get_node("%" + label_name) as Label).text


func _buttons(screen: TalentsScreen) -> Array[MasteryNodeButton]:
	return (screen.get_node("%Glyph") as MasteryGlyph).get_buttons()


func _choose_button(screen: TalentsScreen) -> Button:
	return screen.get_node("%ChooseButton") as Button


func test_before_the_game_is_loaded_the_screen_says_so() -> void:
	var screen := _build_screen()

	assert_true((screen.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((screen.get_node("%Content") as Control).visible)


func test_the_header_shows_kills_and_the_way_to_the_first_rank() -> void:
	start_game_with(_with_fireball(50))
	var screen := _build_screen()

	assert_eq(_text(screen, "TreeTitleLabel"), "Feuerball-Talente")
	assert_eq(_text(screen, "KillsLabel"), "50 Kills")
	assert_eq(_text(screen, "NextRankLabel"), "Noch 150 Kills bis Rang 1")
	assert_almost_eq((screen.get_node("%NextRankBar") as ProgressBar).value, 0.25, 1e-6)


func test_after_the_last_rank_the_header_says_so() -> void:
	start_game_with(_with_fireball(1234567))
	var screen := _build_screen()

	assert_eq(_text(screen, "KillsLabel"), "1.234.567 Kills")
	assert_eq(_text(screen, "NextRankLabel"), "Alle Ränge freigeschaltet")


func test_locked_nodes_show_the_lock_and_their_threshold() -> void:
	start_game_with(_with_fireball(10))
	var screen := _build_screen()

	var buttons := _buttons(screen)
	assert_eq(buttons.size(), 11, "Ränge 1 bis 5 mit 2, 3, 2, 3 und 1 Option")
	for button in buttons:
		assert_eq(button.state, MasteryCalc.NodeState.LOCKED)
		assert_eq(button.text, "🔒")
	assert_string_contains(buttons[0].tooltip_text, "ab 200 Kills")
	assert_string_contains(buttons[2].tooltip_text, "ab 1.000 Kills")


func test_a_click_on_a_locked_node_shows_it_without_a_choose_button() -> void:
	start_game_with(_with_fireball(10))
	var screen := _build_screen()

	_buttons(screen)[0].pressed.emit()

	assert_eq(_text(screen, "DetailTitleLabel"), "Rang 1 · Glutkraft")
	assert_eq(_text(screen, "DetailStatusLabel"), "ab 200 Kills")
	assert_false(_choose_button(screen).visible)


func test_a_free_node_shows_its_values_and_can_be_chosen() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()
	assert_eq(_buttons(screen)[1].state, MasteryCalc.NodeState.AVAILABLE)

	_buttons(screen)[1].pressed.emit()
	assert_eq(_text(screen, "DetailStrengthLabel"), "+15 % Geschosstempo")
	assert_true(_choose_button(screen).visible)
	_choose_button(screen).pressed.emit()

	assert_eq(GameState.get_mastery_progress(FIREBALL).get_chosen_option_index(0), 1)
	assert_eq(_buttons(screen)[1].state, MasteryCalc.NodeState.CHOSEN)
	assert_eq(_buttons(screen)[1].text, "💨✓")
	assert_eq(_buttons(screen)[0].state, MasteryCalc.NodeState.ALTERNATIVE)
	assert_eq(_text(screen, "DetailStatusLabel"), "Gewählt")
	assert_false(_choose_button(screen).visible)
	assert_eq(repository.saved_documents.size(), 1)


func test_the_alternative_can_be_chosen_instead() -> void:
	start_game_with(_with_fireball(200, [1] as Array[int]))
	var screen := _build_screen()

	_buttons(screen)[0].pressed.emit()
	_choose_button(screen).pressed.emit()

	assert_eq(GameState.get_mastery_progress(FIREBALL).get_chosen_option_index(0), 0)
	assert_eq(GameState.get_mastery_progress(FIREBALL).total_kills, 200)


func test_without_a_click_the_detail_area_asks_for_one() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()

	assert_eq(_text(screen, "DetailTitleLabel"), "Klicke einen Knoten an, um ihn anzusehen.")
	assert_false(_choose_button(screen).visible)


func test_new_kills_refresh_the_screen() -> void:
	start_game_with(_with_fireball(10))
	var screen := _build_screen()

	GameState.record_combat_totals(
		CombatRunTotals.create(0.0, 190, 0, 0, {FIREBALL: 190} as Dictionary[StringName, int])
	)

	assert_eq(_text(screen, "KillsLabel"), "200 Kills")
	assert_eq(_buttons(screen)[0].state, MasteryCalc.NodeState.AVAILABLE)


func test_the_list_offers_the_fireball_and_greys_out_what_is_still_to_come() -> void:
	start_game_with(_with_fireball(0))
	var screen := _build_screen()

	var entries := screen.get_node("%AbilityList").get_children()
	var fireball_entry := entries[0] as Button
	assert_eq(fireball_entry.text, "Feuerball")
	assert_true(fireball_entry.button_pressed)
	assert_eq(entries.size(), 4)
	for coming_entry: Node in entries.slice(1):
		assert_true((coming_entry as Button).disabled)
		assert_string_contains((coming_entry as Button).text, "bald verfügbar")


func test_the_dev_tools_exist_only_in_a_debug_build() -> void:
	start_game_with(_with_fireball(0))

	assert_false((_build_screen(false).get_node("%DevRow") as Control).visible)
	assert_true((_build_screen(true).get_node("%DevRow") as Control).visible)


func test_the_dev_tools_add_kills_unlock_every_rank_and_reset() -> void:
	start_game_with(_with_fireball(0))
	var buttons := _dev_buttons(_build_screen(true))
	assert_eq((buttons[0] as Button).text, "Dev: +200 Kills")

	(buttons[0] as Button).pressed.emit()
	assert_eq(GameState.get_mastery_progress(FIREBALL).total_kills, 200)
	GameState.debug_reset_mastery(FIREBALL)
	(buttons[1] as Button).pressed.emit()
	var last_threshold := game_content.mastery.get_tree(FIREBALL).ranks[-1].required_kills
	assert_eq(GameState.get_mastery_progress(FIREBALL).total_kills, last_threshold)
	(buttons[2] as Button).pressed.emit()

	assert_eq(GameState.get_mastery_progress(FIREBALL).total_kills, 0)


func test_switching_rank_four_names_the_master_card_that_comes_into_the_pool() -> void:
	start_game_with(_with_fireball(15000, [0, 0, 0, 2] as Array[int]))
	var screen := _build_screen()
	var message := screen.get_node("%MessageLabel") as Label

	screen.select_node(3, 0)
	_choose_button(screen).pressed.emit()

	assert_eq(message.text, "Neu im Level-up-Pool: Korona")
	assert_true(message.visible)
	assert_eq(message.theme_type_variation, &"AccentLabel", "ein Hinweis, kein Fehler")


func test_a_choice_without_a_new_master_card_shows_no_hint() -> void:
	start_game_with(_with_fireball(15000, [0, 0, 0, 2] as Array[int]))
	var screen := _build_screen()

	screen.select_node(0, 1)
	_choose_button(screen).pressed.emit()

	assert_false((screen.get_node("%MessageLabel") as Label).visible)


func test_the_master_card_node_shows_no_empty_value_line() -> void:
	start_game_with(_with_fireball(15000, [0, 0, 0, 0] as Array[int]))
	var screen := _build_screen()

	screen.select_node(4, 0)

	assert_false((screen.get_node("%DetailStrengthLabel") as Label).visible)
	assert_true((screen.get_node("%DetailDescriptionLabel") as Label).visible)
