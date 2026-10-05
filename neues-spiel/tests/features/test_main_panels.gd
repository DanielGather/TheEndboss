extends MainTestCase

# Portiert aus App.tsx und featureRegistry.ts (TheIdle), ohne TS-Test (die Referenz hat keinen
# dafür): welches Panel zu welchem Feature der Navigation gehört. Belegt sind Schmelze, Schmiede,
# Charakter und Profil; der Dungeon zeigt den Platzhalter "kommt später". Der Boss hat kein Panel:
# sein Knopf öffnet die Arena (test_main_fullscreen.gd), die Panels sind darum fünf, nicht sechs.
# Navigation, Laden und Ladefehler: test_main.gd.


func test_the_first_panel_is_the_smelting_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[0] is SmeltingPanel)


func test_the_second_panel_is_the_smithing_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[1] is SmithingPanel)


func test_the_fourth_panel_is_the_character_screen() -> void:
	var main := build_main()

	var character_screen := panels(main)[3]
	assert_not_null(character_screen.find_child("StatList", true, false))
	assert_not_null(character_screen.find_child("GridHost", true, false))


func test_the_fifth_panel_is_the_profile_screen() -> void:
	var main := build_main()

	var profile_screen := panels(main)[4]
	assert_not_null(profile_screen.find_child("AccountStatsPanel", true, false))
	assert_not_null(profile_screen.find_child("ResetProgressButton", true, false))


func test_the_feature_without_a_scene_shows_the_placeholder() -> void:
	var main := build_main()

	assert_true(panels(main)[2] is PlaceholderPanel)


func test_the_boss_has_no_panel() -> void:
	var main := build_main()

	assert_eq(panels(main).size(), 5)
	for panel in panels(main):
		assert_false(panel is BossArena)


func test_the_placeholder_names_the_feature_and_says_it_comes_later() -> void:
	var main := build_main()

	nav_buttons(main)[3].pressed.emit()

	var placeholder := panels(main)[2] as PlaceholderPanel
	assert_true(placeholder.visible)
	var title := placeholder.get_node("%TitledPanel").get_node("%TitleLabel") as Label
	assert_eq(title.text, "DUNGEON")
	assert_eq((placeholder.get_node("%MessageLabel") as Label).text, "Kommt später.")
