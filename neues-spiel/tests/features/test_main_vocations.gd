extends MainTestCase

# Neu (PRD Berufungen und Passivbaum 4.1/4.5, Etappe 4): Die Berufung hat einen Eintrag in der
# Navigation (Gruppe Figur, nach dem Passivbaum), der ein Vollbild öffnet. Vor dem ersten Sieg über
# den Deathknight ist er blass, trägt ein Schloss und nennt den Grund; danach zeigt ein Punkt, dass
# eine Wahl wartet, bis eine Berufung gewählt ist. Der Enzyklopädie-Knopf im Vollbild öffnet die
# Enzyklopädie.


func _vocation_button(main: MainScreen) -> Button:
	for button in nav_buttons(main):
		if button.text == "Berufung":
			return button
	return null


func _with_tiers(tiers: Dictionary[String, int], vocation_id: StringName = &"") -> SaveData:
	var save_data := SaveData.create_new(game_content).with_boss_records(
		VocationFixture.records(tiers)
	)
	if vocation_id == &"":
		return save_data
	return save_data.with_meta_progression(
		save_data.meta_progression.with_vocation(VocationState.create(vocation_id))
	)


func test_before_the_deathknight_the_entry_is_locked_and_names_the_reason() -> void:
	start_game_with(_with_tiers({"warlock": 1}))
	var main := build_main()
	var button := _vocation_button(main)

	assert_not_null(button)
	assert_string_contains(button.tooltip_text, "Deathknight")
	assert_lt(button.modulate.a, 1.0, "blass")
	assert_eq(button.icon, main.navigation_ui_config.locked_icon)
	assert_null(button.get_node_or_null(^"AttentionDot"))


func test_after_the_victory_a_dot_waits_until_a_vocation_is_chosen() -> void:
	start_game_with(_with_tiers({"warlock": 1}))
	var main := build_main()
	var button := _vocation_button(main)

	GameState.record_boss_result("deathknight", true, 60000, 0, "test", 1)

	assert_eq(button.tooltip_text, "", "frei")
	assert_eq(button.modulate.a, 1.0)
	assert_not_null(button.get_node_or_null(^"AttentionDot"))
	assert_true(GameState.choose_vocation(&"pyromant").is_ok)
	assert_null(button.get_node_or_null(^"AttentionDot"), "gewählt: kein Punkt mehr")


func test_the_entry_opens_the_window_and_its_encyclopedia_button_works() -> void:
	start_game_with(_with_tiers({"deathknight": 1}, &"pyromant"))
	var main := build_main()

	_vocation_button(main).pressed.emit()
	var screens := main.find_children("*", "VocationScreen", true, false)
	assert_eq(screens.size(), 1)
	var screen := screens[0] as VocationScreen
	(screen.get_page().get_node("%EncyclopediaButton") as EncyclopediaButton).pressed.emit()

	assert_false(screen.is_inside_tree(), "das Vollbild schließt")
	assert_true((main.get_panel(FeatureFlags.Feature.ENCYCLOPEDIA) as Control).visible)
