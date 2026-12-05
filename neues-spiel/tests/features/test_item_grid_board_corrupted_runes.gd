extends ItemGridBoardTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4 und 6.6, Etappe 6): Eine verderbte Rune im Lager
# nennt im Infokasten ihren Zusatzbonus in dessen Akzentfarbe und ihre Wirkung auf ihrer Stufe
# (auch auf Stufe 4, die es nur durch Überladen gibt). Ohne Bonus fehlt die Zeile. Seit Etappe 9
# trägt sie im Lager ihren Rahmen mit glimmenden Rissen und dem Zeichen ihres Bonus (ohne Bonus nur
# den Rahmen); eine gewöhnliche Rune hat keinen.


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
			game_content.runes.get_corrupted_item("corrupted_rune_pierce_4"),
			game_content.runes.ui,
			bonus
		)
	)
	assert_string_contains(view.extra_tooltip_lines[1], "Stufe 4")


func test_with_alt_a_piece_explains_its_bonus() -> void:
	# Wunsch 05.12. (Daniel): Alt zeigt im Infokasten, was der Zusatzbonus genau tut.
	var view := _view_with_piece(&"unleashed")
	var bonus := game_content.runes.corruption.get_bonus(&"unleashed")

	assert_eq(view.detail_tooltip_lines.size(), 2)
	assert_eq(view.detail_tooltip_lines[0], "Entfesselt: " + bonus.describe())
	assert_string_contains(view.detail_tooltip_lines[1], "Erlassener Preis")


func test_a_piece_without_a_bonus_has_no_bonus_line() -> void:
	var view := _view_with_piece(&"")

	assert_eq(view.accent_tooltip_line, "")
	assert_eq(view.extra_tooltip_lines.size(), 2)
	assert_eq(view.detail_tooltip_lines, [] as Array[String])


func test_a_piece_wears_its_frame_with_the_sign_of_its_bonus() -> void:
	var view := _view_with_piece(&"voracious")

	var mark := view.get_corruption_mark()
	assert_not_null(mark)
	assert_eq(mark.get_bonus(), game_content.runes.corruption.get_bonus(&"voracious"))
	assert_eq(mark.size, view.size, "über dem ganzen Feld")
	assert_eq(mark.mouse_filter, Control.MOUSE_FILTER_IGNORE, "nimmt keine Maus an")


func test_a_piece_without_a_bonus_wears_the_frame_without_a_sign() -> void:
	var view := _view_with_piece(&"")

	assert_not_null(view.get_corruption_mark())
	assert_null(view.get_corruption_mark().get_bonus())


func test_a_plain_rune_has_no_frame() -> void:
	var save := SaveFixture.with_corrupted_piece(
		SaveData.create_new(game_content), &"pierce", 2, game_content
	)
	var holdings := SaveFixture.holdings_with(
		{RuneItemDef.support_item_id(&"pierce", 1): 2} as Dictionary[String, int],
		game_content,
		save.holdings
	)
	start_game_with(save.with_holdings(holdings))
	var board := build_board(GridLayouts.GridName.STORAGE)

	for view: GridItemView in board.find_children("*", "GridItemView", true, false):
		if view.get_item() is RuneItemDef:
			assert_null(view.get_corruption_mark(), view.instance_id)
