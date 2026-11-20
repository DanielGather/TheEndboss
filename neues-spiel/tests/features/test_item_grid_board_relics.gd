extends ItemGridBoardTestCase

# PRD_Sockel_Praegen 4.5, Etappe 2: Ein Relikt im Lager zeigt seinen Stein in der Farbe der Stufe
# (kein Schriftzug) und im Infokasten Stufe, Sockel, Wert mit Bereich, Wurf und den Hinweis.


func _relic_view(board: ItemGridBoard) -> GridItemView:
	for view in board.get_item_views():
		if view.instance_id == "relic-0":
			return view
	return null


func test_a_relic_shows_its_gem_and_its_lines() -> void:
	start_with_standard_save()
	GameState.add_debug_relic("glutsplitter", 0.7)
	var board := build_board(GridLayouts.GridName.STORAGE)

	var view := _relic_view(board)

	assert_not_null(view)
	assert_eq(view.quality_look.name_text, "Glutsplitter")
	assert_eq(view.quality_look.color, GameState.game_content.relics.visual.rare_color)
	assert_eq(
		view.quality_look.lines,
		(
			[
				"Selten · 1 Sockel",
				"Feuerball verursacht 17 % (10–20 %) mehr Schaden.",
				"Wurf 70 %",
				"Wirkt nur im Dungeon. Wird beim Prägen verbraucht.",
			]
			as Array[String]
		)
	)
	assert_eq(view.find_children("*", "RelicGemIcon", true, false).size(), 1)
	assert_false(view.get_node("%NameLabel").visible, "kein Schriftzug")


func test_a_right_click_on_a_relic_selects_it() -> void:
	start_with_standard_save()
	GameState.add_debug_relic("magnetstein", 0.5)
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	_relic_view(board).selected.emit("relic-0")

	assert_signal_emitted_with_parameters(board, "item_selected", ["relic-0"])
