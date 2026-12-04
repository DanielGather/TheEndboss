extends ItemGridBoardTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4 und 6.6, Etappe 6): Eine verderbte Rune im Lager
# nennt im Infokasten ihren Zusatzbonus in dessen Akzentfarbe und ihre Wirkung auf ihrer Stufe
# (auch auf Stufe 4, die es nur durch Überladen gibt). Ohne Bonus fehlt die Zeile.


func _view_with_piece(bonus_id: StringName) -> GridItemView:
	start_game_with(
		SaveFixture.with_corrupted_piece(
			SaveData.create_new(game_content), &"pierce", 4, game_content, bonus_id
		)
	)
	return view_of(build_board(GridLayouts.GridName.STORAGE), "corrupted-rune-0")


func test_a_piece_with_a_bonus_names_it_in_its_accent_color() -> void:
	var view := _view_with_piece(&"unleashed")
	var bonus := game_content.runes.corruption.get_bonus(&"unleashed")

	assert_eq(view.accent_tooltip_line, "Zusatzbonus: Entfesselt")
	assert_eq(view.accent_tooltip_color, bonus.accent_color)
	assert_eq(
		view.extra_tooltip_lines,
		RuneTexts.build_corrupted_item_lines(
			game_content.runes.get_corrupted_item("corrupted_rune_pierce_4"), game_content.runes.ui
		)
	)
	assert_string_contains(view.extra_tooltip_lines[1], "Stufe 4")


func test_a_piece_without_a_bonus_has_no_bonus_line() -> void:
	var view := _view_with_piece(&"")

	assert_eq(view.accent_tooltip_line, "")
	assert_eq(view.extra_tooltip_lines.size(), 2)
