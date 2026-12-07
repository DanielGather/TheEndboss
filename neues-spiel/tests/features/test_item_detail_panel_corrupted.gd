extends ItemDetailPanelTestCase

# Item-Umbau Teil 2, Etappe 7 (PRD Item-Umschmieden 6): Das Detail-Fenster (Rechtsklick) zeigt bei
# verderbter Ausrüstung dieselbe Zeile wie der Infokasten („Verderbt – Affixe und Qualität stehen
# fest“, `ItemCorruptionConfig.corrupted_note`) in ihrer Farbe; ein anderes Stück blendet sie aus.


func _start_with_corrupted_hat() -> void:
	start_with_hat()
	var hat := GameState.save_data.meta_progression.gear.get_affixes(HAT)
	var corrupted := ItemAffixes.create(
		hat.base_value, hat.affixes, hat.socket_count, hat.origin_id, true
	)
	start_game_with(SaveFixture.with_affixes(GameState.save_data, HAT, corrupted))


func test_a_corrupted_piece_shows_the_line_in_its_color() -> void:
	_start_with_corrupted_hat()
	var corruption := GameState.game_content.reforge_config.corruption

	var panel := build_panel_with_hat_selected()

	assert_true(is_shown(panel, "CorruptedLabel"))
	assert_eq(label_text(panel, "CorruptedLabel"), "Verderbt – Affixe und Qualität stehen fest")
	assert_eq(
		(panel.get_node("%CorruptedLabel") as Label).get_theme_color(&"font_color"),
		corruption.corrupted_text_color
	)


func test_an_uncorrupted_piece_has_no_line() -> void:
	start_with_hat()

	var panel := build_panel_with_hat_selected()

	assert_false(is_shown(panel, "CorruptedLabel"))


func test_selecting_another_piece_hides_the_line() -> void:
	_start_with_corrupted_hat()
	var panel := build_panel_with_hat_selected()

	panel.show_selection(RING)

	assert_false(is_shown(panel, "CorruptedLabel"))
