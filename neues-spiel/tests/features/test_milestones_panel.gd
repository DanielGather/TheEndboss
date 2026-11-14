extends UiStateTestCase

# Neu (PRD Account-Meilensteine 6.1): Das Profil hat die Reiter „Übersicht“ und „Meilensteine“; der
# Reiter zeigt Gesamt-Kills, den Weg zum nächsten Meilenstein, freie Punkte, die sechs Boni mit „−“
# und „+“ und die nächsten Meilensteine. Echter Inhalt: 10/50/200/1.000 Kills = 1/1/1/2 Punkte,
# Leben +50 je Punkt.

const ProfileScreenScene = preload("res://src/features/profile/profile_screen.tscn")


func _with_meta(kills: int, points: Dictionary[Stats.StatKey, int] = {}) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(kills, points)
	)


func _build_screen() -> ProfileScreen:
	return add_child_autofree(ProfileScreenScene.instantiate()) as ProfileScreen


func _panel(screen: ProfileScreen) -> MilestonesPanel:
	return screen.get_node("%MilestonesPanel") as MilestonesPanel


func _text(screen: ProfileScreen, label_name: String) -> String:
	return (_panel(screen).get_node("%" + label_name) as Label).text


func _row(screen: ProfileScreen, stat: Stats.StatKey) -> MilestoneBonusRow:
	for row in _panel(screen).get_rows():
		if row.get_stat() == stat:
			return row
	return null


func test_the_overview_is_shown_first_and_the_tab_switches_to_the_milestones() -> void:
	start_game_with(_with_meta(0))
	var screen := _build_screen()

	assert_true(screen.get_node("%OverviewPage").visible)
	assert_false(_panel(screen).visible)
	(screen.get_node("%MilestonesTabButton") as Button).pressed.emit()

	assert_false(screen.get_node("%OverviewPage").visible)
	assert_true(_panel(screen).visible)
	assert_eq(screen.get_tab(), ProfileScreen.Tab.MILESTONES)
	assert_true((screen.get_node("%MilestonesTabButton") as Button).button_pressed)


func test_the_header_shows_kills_the_way_to_the_next_milestone_and_free_points() -> void:
	start_game_with(_with_meta(120))
	var screen := _build_screen()

	assert_eq(_text(screen, "MilestoneKillsLabel"), "120 Gesamt-Kills")
	assert_eq(_text(screen, "NextMilestoneLabel"), "Noch 80 Kills bis 200 · Belohnung: 1")
	assert_eq(_text(screen, "AvailablePointsLabel"), "Freie Punkte: 2")
	assert_almost_eq(
		(_panel(screen).get_node("%NextMilestoneBar") as ProgressBar).ratio, 0.466, 0.01
	)


func test_every_bonus_has_a_row_and_plus_needs_a_free_point() -> void:
	start_game_with(_with_meta(9))
	var screen := _build_screen()

	assert_eq(_panel(screen).get_rows().size(), 6)
	var hp_row := _row(screen, Stats.StatKey.MAX_HP)
	assert_true((hp_row.get_node("%PlusButton") as Button).disabled, "kein Punkt frei")
	assert_true((hp_row.get_node("%MinusButton") as Button).disabled, "nichts verteilt")


func test_plus_invests_a_point_and_minus_gives_it_back() -> void:
	start_game_with(_with_meta(50))
	var screen := _build_screen()
	var hp_row := _row(screen, Stats.StatKey.MAX_HP)

	(hp_row.get_node("%PlusButton") as Button).pressed.emit()

	assert_eq(GameState.get_meta_progression().get_invested(Stats.StatKey.MAX_HP), 1)
	assert_eq((hp_row.get_node("%PointsLabel") as Label).text, "Punkte: 1")
	assert_eq((hp_row.get_node("%ValueLabel") as Label).text, "+5 Leben")
	(_row(screen, Stats.StatKey.ATTACK_DAMAGE).get_node("%PlusButton") as Button).pressed.emit()
	var attack_value := _row(screen, Stats.StatKey.ATTACK_DAMAGE).get_node("%ValueLabel") as Label
	assert_eq(attack_value.text, "+0,01 Angriffsschaden", "deutsches Komma")
	assert_eq(_text(screen, "AvailablePointsLabel"), "Freie Punkte: 0")
	(hp_row.get_node("%MinusButton") as Button).pressed.emit()
	assert_eq(GameState.get_available_milestone_points(), 1)


func test_the_next_milestones_are_listed() -> void:
	start_game_with(_with_meta(60))
	var screen := _build_screen()

	var lines := _panel(screen).get_node("%UpcomingList").get_children()
	assert_eq(lines.size(), 5)
	assert_eq((lines[0] as Label).text, "200 Kills → +1")
	assert_eq((lines[1] as Label).text, "1.000 Kills → +2")


func test_after_the_last_milestone_the_header_says_so() -> void:
	start_game_with(_with_meta(99999999))
	var screen := _build_screen()

	assert_eq(_text(screen, "NextMilestoneLabel"), "Alle Meilensteine erreicht")
	assert_false(_panel(screen).get_node("%UpcomingHeadingLabel").visible)


func test_the_ui_config_is_valid() -> void:
	var config := load("res://src/config/meta/milestones_ui_config.tres") as MilestonesUiConfig

	assert_eq(config.validate(), [] as Array[String])


func _build_panel(is_debug_build: bool) -> MilestonesPanel:
	var panel := (
		load("res://src/features/profile/milestones_panel.tscn").instantiate() as MilestonesPanel
	)
	panel.is_debug_build = is_debug_build
	return add_child_autofree(panel) as MilestonesPanel


func test_the_dev_row_is_only_there_in_a_debug_build() -> void:
	start_game_with(_with_meta(0))

	assert_false(_build_panel(false).get_node("%MilestonesDevRow").visible)
	assert_true(_build_panel(true).get_node("%MilestonesDevRow").visible)


func test_the_dev_buttons_add_kills_withdraw_all_points_and_reset() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.MAX_HP: 1}
	start_game_with(_with_meta(10, points))
	var dev_buttons := _build_panel(true).get_node("%MilestonesDevRow").get_children()

	(dev_buttons[0] as Button).pressed.emit()
	assert_eq(GameState.get_meta_progression().total_kill_count, 1010)
	(dev_buttons[1] as Button).pressed.emit()
	assert_eq(GameState.get_meta_progression().get_invested_total(), 0)
	(dev_buttons[2] as Button).pressed.emit()
	assert_eq(GameState.get_meta_progression().total_kill_count, 0)
