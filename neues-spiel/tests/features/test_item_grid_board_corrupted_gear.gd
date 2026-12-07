extends ItemGridBoardTestCase

# Item-Umbau Teil 2, Etappe 6 (PRD Item-Umschmieden 6.1): Ein verderbtes Rüstungs- oder Schmuckstück
# trägt im Raster dieselbe Marke wie eine verderbte Rune (Rand und glimmende Risse, ohne Zeichen)
# und nennt im Infokasten, dass Affixe und Qualität feststehen, in der Textfarbe des Verderbens.
# Ein gewöhnliches Stück hat beides nicht.


func _hat_view(corrupted: bool) -> GridItemView:
	var piece := SaveFixture.rolled_piece(
		&"life", 6, 0.0, [SaveFixture.rolled(&"life_regen", 6, 0.0)], 1, "crypt"
	)
	if corrupted:
		piece = piece.with_corruption()
	start_game_with(SaveFixture.with_affixes(standard_save(), HAT, piece))
	return view_of(build_board(GridLayouts.GridName.ACTIVE), HAT)


func test_a_corrupted_piece_wears_the_mark_without_a_sign() -> void:
	var view := _hat_view(true)

	var mark := view.get_corruption_mark()
	assert_not_null(mark)
	assert_null(mark.get_bonus())
	assert_eq(mark.size, view.size, "über dem ganzen Stück")


func test_a_corrupted_piece_names_it_in_the_tooltip() -> void:
	var view := _hat_view(true)
	var config := game_content.reforge_config.corruption

	assert_eq(view.accent_tooltip_line, "Verderbt – Affixe und Qualität stehen fest")
	assert_eq(view.accent_tooltip_color, config.corrupted_text_color)


func test_a_plain_piece_has_neither() -> void:
	var view := _hat_view(false)

	assert_null(view.get_corruption_mark())
	assert_eq(view.accent_tooltip_line, "")
