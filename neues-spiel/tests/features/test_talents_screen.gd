extends UiStateTestCase

# Neu (PRD Feuerball-Talentbaum 8.2): der Talente-Screen mit dem echten Feuerball-Baum (Rang 1 ab
# 200 Kills: Glutkraft +10 % Schaden oder Windfeuer +15 % Geschosstempo). Er liest nur den
# `GameState`; die Wahl geht über `GameState.confirm_mastery_choices`.

const TalentsScreenScene = preload("res://src/features/talents/talents_screen.tscn")
const FIREBALL: StringName = &"fireball"


func _with_fireball(kills: int, chosen: Array[int] = [], gold: int = 10) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		FIREBALL: AbilityMasteryProgress.create(FIREBALL, kills, chosen)
	}
	var save := SaveData.create_new(game_content).with_ability_mastery(mastery)
	return save.with_meta_progression(save.meta_progression.with_economy(EconomyState.create(gold)))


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


func _confirm_button(screen: TalentsScreen) -> Button:
	return screen.get_node("%ConfirmButton") as Button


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


func test_the_tree_grows_from_the_top_down() -> void:
	start_game_with(_with_fireball(0))
	var screen := _build_screen()
	await wait_process_frames(2)

	var previous_y := -INF
	for button in _buttons(screen):
		if button.option_index == 0:
			assert_gt(button.position.y, previous_y, "Rang %d" % (button.rank_index + 1))
			previous_y = button.position.y


# Wunsch von Daniel, 05.12.2026: ein Kill, aber zwei Kills.
func test_one_kill_is_singular() -> void:
	start_game_with(_with_fireball(1))
	assert_eq(_text(_build_screen(), "KillsLabel"), "1 Kill")

	start_game_with(_with_fireball(199))
	assert_eq(_text(_build_screen(), "NextRankLabel"), "Noch 1 Kill bis Rang 1")


func test_after_the_last_rank_the_header_says_so() -> void:
	start_game_with(_with_fireball(1234567))
	var screen := _build_screen()

	assert_eq(_text(screen, "KillsLabel"), "1.234.567 Kills")
	assert_eq(_text(screen, "NextRankLabel"), "Alle Ränge freigeschaltet")


func test_locked_nodes_show_the_lock_and_their_threshold() -> void:
	start_game_with(_with_fireball(10))
	var screen := _build_screen()

	var buttons := _buttons(screen)
	assert_eq(buttons.size(), 24, "Ränge 1 bis 8 mit 2, 3, 3, 4, 3, 3, 3 und 3 Optionen")
	for button in buttons:
		assert_eq(button.state, MasteryCalc.NodeState.LOCKED)
		assert_eq(button.get_badge_text(), "🔒")
		assert_not_null(button.material, "gesperrt = grau")
	assert_string_contains(buttons[0].tooltip_text, "ab 200 Kills")
	assert_string_contains(buttons[2].tooltip_text, "ab 1.000 Kills")


func test_a_click_on_a_locked_node_shows_it_without_selecting_it() -> void:
	start_game_with(_with_fireball(10))
	var screen := _build_screen()

	_buttons(screen)[0].pressed.emit()

	assert_eq(_text(screen, "DetailTitleLabel"), "Rang 1 · Glutkraft")
	assert_eq(_text(screen, "DetailStatusLabel"), "ab 200 Kills")
	assert_true(_confirm_button(screen).disabled)


func test_a_click_selects_a_node_and_only_confirming_saves_it() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()
	assert_eq(_buttons(screen)[1].state, MasteryCalc.NodeState.AVAILABLE)
	assert_true(_confirm_button(screen).disabled)

	_buttons(screen)[1].pressed.emit()
	assert_eq(_text(screen, "DetailStrengthLabel"), "+15 % Geschosstempo")
	assert_eq(_text(screen, "DetailStatusLabel"), "Ausgewählt, noch nicht bestätigt")
	assert_eq(_buttons(screen)[1].get_badge_text(), "+")
	assert_eq(GameState.get_mastery_progress(FIREBALL).get_chosen_option_index(0), -1)
	_confirm_button(screen).pressed.emit()

	assert_eq(GameState.get_mastery_progress(FIREBALL).get_chosen_option_index(0), 1)
	assert_eq(_buttons(screen)[1].state, MasteryCalc.NodeState.CHOSEN)
	assert_eq(_buttons(screen)[1].get_badge_text(), "✓")
	assert_null(_buttons(screen)[1].material, "gewählt = farbig")
	assert_eq(_buttons(screen)[0].state, MasteryCalc.NodeState.ALTERNATIVE)
	assert_eq(_text(screen, "DetailStatusLabel"), "Gewählt")
	assert_true(_confirm_button(screen).disabled)
	assert_eq(repository.saved_documents.size(), 1)


func test_the_alternative_can_be_chosen_instead() -> void:
	start_game_with(_with_fireball(200, [1] as Array[int]))
	var screen := _build_screen()

	_buttons(screen)[0].pressed.emit()
	_confirm_button(screen).pressed.emit()

	assert_eq(GameState.get_mastery_progress(FIREBALL).get_chosen_option_index(0), 0)
	assert_eq(GameState.get_mastery_progress(FIREBALL).total_kills, 200)


func test_without_a_click_the_detail_area_asks_for_one() -> void:
	start_game_with(_with_fireball(200))
	var screen := _build_screen()

	assert_eq(
		_text(screen, "PickHintLabel"), "Linksklick wählt ein Talent aus, Rechtsklick wählt es ab."
	)
	assert_true(_confirm_button(screen).disabled)


func test_new_kills_refresh_the_screen() -> void:
	start_game_with(_with_fireball(10))
	var screen := _build_screen()

	GameState.record_combat_totals(
		CombatRunTotals.create(0.0, 190, 0, 0, {FIREBALL: 190} as Dictionary[StringName, int])
	)

	assert_eq(_text(screen, "KillsLabel"), "200 Kills")
	assert_eq(_buttons(screen)[0].state, MasteryCalc.NodeState.AVAILABLE)


# Geändert (PRD Talentbäume der Zauber 8): Die Leiste steht auch mit nur einem Baum da, mit einem
# Eintrag je Fertigkeits-Rune (vorher ausgeblendet, solange es nur den Feuerball-Baum gab).
func test_the_list_shows_every_spell_even_with_a_single_tree() -> void:
	start_game_with(_with_fireball(0))
	var list := _build_screen().get_node("%AbilityList") as Control

	var entries := list.get_children().filter(
		func(child: Node) -> bool: return child is TalentSpellButton
	)
	assert_eq(entries.size(), game_content.runes.skill_runes.size())
	assert_true(list.visible)


func test_an_unreachable_node_names_the_way_and_cannot_be_chosen() -> void:
	start_game_with(_with_fireball(1000, [0] as Array[int]))
	var screen := _build_screen()

	screen.select_node(1, 2)

	assert_eq(_buttons(screen)[4].state, MasteryCalc.NodeState.UNREACHABLE)
	assert_eq(_buttons(screen)[4].get_badge_text(), "🔒")
	assert_string_contains(_buttons(screen)[4].tooltip_text, "Windfeuer")
	assert_eq(_text(screen, "DetailStatusLabel"), "Nur erreichbar über: Windfeuer")
	assert_true(_confirm_button(screen).disabled)


func test_the_dev_tools_exist_only_in_a_debug_build() -> void:
	start_game_with(_with_fireball(0))

	assert_false((_build_screen(false).get_node("%DebugBox") as Control).visible)
	assert_true((_build_screen(true).get_node("%DebugBox") as Control).visible)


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


func test_switching_rank_six_names_the_master_card_that_comes_into_the_pool() -> void:
	start_game_with(_with_fireball(15000, [0, 0, 0, 0, 0, 1, 1, 0] as Array[int]))
	var screen := _build_screen()
	var message := screen.get_node("%MessageLabel") as Label

	screen.select_node(5, 0)
	screen.select_node(6, 0)
	screen.select_node(7, 0)
	_confirm_button(screen).pressed.emit()

	assert_eq(message.text, "Neu im Level-up-Pool: Korona")
	assert_true(message.visible)
	assert_eq(message.theme_type_variation, &"AccentLabel", "ein Hinweis, kein Fehler")


func test_a_choice_without_a_new_master_card_shows_no_hint() -> void:
	start_game_with(_with_fireball(15000, [0, 0, 0, 0, 0, 1, 1, 0] as Array[int]))
	var screen := _build_screen()

	screen.select_node(0, 1)
	_confirm_button(screen).pressed.emit()

	assert_false((screen.get_node("%MessageLabel") as Label).visible)


func test_the_master_card_node_shows_no_empty_value_line() -> void:
	start_game_with(_with_fireball(15000, [0, 0, 0, 0, 0, 0, 0, 0] as Array[int]))
	var screen := _build_screen()

	screen.select_node(7, 0)

	assert_false((screen.get_node("%DetailStrengthLabel") as Label).visible)
	assert_true((screen.get_node("%DetailDescriptionLabel") as Label).visible)


func test_switching_shows_its_price_and_needs_the_gold() -> void:
	start_game_with(_with_fireball(200, [0] as Array[int], 0))
	var screen := _build_screen()

	screen.select_node(0, 1)

	assert_eq(_confirm_button(screen).text, "Es fehlen 1 Gold")
	assert_eq(_text(screen, "CostLabel"), "Kosten: 1 Gold · du hast 0")
	assert_true(_confirm_button(screen).disabled)

	GameState.earn_gold(1)

	assert_false(_confirm_button(screen).disabled, "neues Gold zählt sofort")
	_confirm_button(screen).pressed.emit()
	assert_eq(GameState.get_gold_amount(), 0)
	assert_eq(_text(screen, "DetailStatusLabel"), "Gewählt")
