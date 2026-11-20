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
				"Feuerball verursacht 17 % mehr Schaden.",
				"Wirkt nur im Dungeon. Wird beim Prägen verbraucht.",
			]
			as Array[String]
		)
	)
	assert_eq(
		view.quality_look.detail_lines,
		["Schaden: 17 % (möglich 10–20 %)", "Wurf 70 %"] as Array[String],
		"nur mit Alt"
	)
	assert_eq(view.value_text, "17%", "der Wert steht auf dem Stein")
	assert_eq(view.find_children("*", "RelicGemIcon", true, false).size(), 1)
	assert_false(view.get_node("%NameLabel").visible, "kein Schriftzug")


func test_a_right_click_on_a_relic_selects_it() -> void:
	start_with_standard_save()
	GameState.add_debug_relic("magnetstein", 0.5)
	var board := build_board(GridLayouts.GridName.STORAGE)
	watch_signals(board)

	_relic_view(board).selected.emit("relic-0")

	assert_signal_emitted_with_parameters(board, "item_selected", ["relic-0"])


func test_the_tooltip_shows_range_and_roll_only_while_alt_is_held() -> void:
	start_with_standard_save()
	GameState.add_debug_relic("glutsplitter", 0.7)
	var view := _relic_view(build_board(GridLayouts.GridName.STORAGE))
	var tooltip := add_child_autofree(view._make_custom_tooltip("")) as ItemTooltip

	var lines := tooltip.get_line_texts()
	assert_false(lines.has("Schaden: 17 % (möglich 10–20 %)"))
	assert_eq(lines[lines.size() - 1], "Alt halten: mehr Infos")
	tooltip.set_details_held(true)
	lines = tooltip.get_line_texts()
	assert_has(lines, "Schaden: 17 % (möglich 10–20 %)")
	assert_has(lines, "Wurf 70 %")
	assert_false(lines.has("Alt halten: mehr Infos"))


func test_an_item_with_a_minted_relic_shows_its_range_with_alt() -> void:
	start_with_standard_save()
	GameState.add_debug_relic("glutsplitter", 0.7)
	GameState.imprint_relic(HAT, "relic-0", -1, true)
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var hat_view: GridItemView = null
	for view in board.get_item_views():
		if view.instance_id == HAT:
			hat_view = view

	assert_eq(
		hat_view.detail_tooltip_lines,
		(
			[
				"Glutsplitter: Feuerball verursacht 17 % mehr Schaden.",
				"Schaden: 17 % (möglich 10–20 %)",
				"Wurf 70 %",
			]
			as Array[String]
		)
	)
