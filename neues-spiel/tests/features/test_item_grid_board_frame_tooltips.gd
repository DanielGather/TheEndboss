extends FrameBoardTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 9.3, seit PRD_Rahmen_Umrandung mit Typen): Zeilen und Werte im
# Infokasten. Erwartete Werte: siehe `FrameBoardTestCase` (Keilrahmen vom Typ Leben).

# Infokasten


func test_an_item_in_the_frame_names_the_frame_and_its_bonus_in_the_tooltip() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(
		view_of(board, HAT).extra_tooltip_lines,
		["Kupferner Keilrahmen (Leben): Leben +25 %"] as Array[String]
	)


func test_an_item_in_a_full_frame_shows_plus_35_percent_full() -> void:
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(
		view_of(board, HAT).extra_tooltip_lines,
		["Kupferner Keilrahmen (Leben): Leben +35 % (voll)"] as Array[String]
	)


func test_an_item_outside_the_frame_has_no_extra_tooltip_line() -> void:
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.STORAGE)

	assert_true(view_of(board, STORAGE_HAT).extra_tooltip_lines.is_empty())


func test_the_values_in_the_tooltip_include_the_frame_bonus() -> void:
	# hat-1 gibt +9 Leben, im Rahmen vom Typ Leben +25 %: 9 * 1,25 = 11,25.
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_almost_eq(view_of(board, HAT)._item_stats.max_hp, 11.25, 0.0001)


func test_the_values_in_a_full_frame_include_both_bonuses() -> void:
	# Voller Rahmen: +25 % + 10 % = +35 %, 9 * 1,35 = 12,15 Leben.
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_almost_eq(view_of(board, HAT)._item_stats.max_hp, 12.15, 0.0001)


func test_the_frame_tooltip_lists_the_bonuses_and_the_fill_level() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(
		view_of(board, FRAME).extra_tooltip_lines,
		(
			[
				"Typ: Leben",
				"Bonusfelder: 9",
				"Leben +25 % für Items in der Fläche",
				"Volle Fläche: weitere +10 %",
				"4 / 9 belegt",
			]
			as Array[String]
		)
	)


func test_the_frame_tooltip_in_the_storage_says_it_works_only_in_the_active_grid() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var lines := view_of(board, STORAGE_FRAME).extra_tooltip_lines

	assert_eq(lines.size(), 5)
	assert_eq(lines[4], "Wirkt nur im aktiven Inventar")
	assert_false("\n".join(lines).contains("belegt"))


func test_the_tooltip_shows_the_extra_lines_under_the_values() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var text := _tooltip_text(view_of(board, HAT))

	assert_string_contains(text, "Kupferner Keilrahmen (Leben): Leben +25 %")
