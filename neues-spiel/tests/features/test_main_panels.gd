extends MainTestCase

# Portiert aus App.tsx und featureRegistry.ts (TheIdle), ohne TS-Test (die Referenz hat keinen
# dafür): welches Panel zu welchem Feature der Navigation gehört. Belegt sind Schmelze, Schmiede,
# Charakter und Profil; Boss und Dungeon zeigen den Platzhalter "kommt später". Navigation, Laden
# und Ladefehler: test_main.gd.


func test_the_first_panel_is_the_smelting_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[0] is SmeltingPanel)


func test_the_second_panel_is_the_smithing_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[1] is SmithingPanel)


func test_the_fifth_panel_is_the_character_screen() -> void:
	var main := build_main()

	var character_screen := panels(main)[4]
	assert_not_null(character_screen.find_child("StatList", true, false))
	assert_not_null(character_screen.find_child("GridHost", true, false))


func test_the_sixth_panel_is_the_profile_screen() -> void:
	var main := build_main()

	var profile_screen := panels(main)[5]
	assert_not_null(profile_screen.find_child("AccountStatsPanel", true, false))
	assert_not_null(profile_screen.find_child("ResetProgressButton", true, false))


func test_the_features_without_a_panel_show_the_placeholder() -> void:
	var main := build_main()

	for panel_index: int in [2, 3]:
		assert_true(panels(main)[panel_index] is PlaceholderPanel, "Panel %d" % panel_index)


func test_the_placeholder_names_the_feature_and_says_it_comes_later() -> void:
	var main := build_main()

	nav_buttons(main)[2].pressed.emit()

	var placeholder := panels(main)[2] as PlaceholderPanel
	assert_true(placeholder.visible)
	var title := placeholder.get_node("%TitledPanel").get_node("%TitleLabel") as Label
	assert_eq(title.text, "BOSS")
	assert_eq((placeholder.get_node("%MessageLabel") as Label).text, "Kommt später.")
