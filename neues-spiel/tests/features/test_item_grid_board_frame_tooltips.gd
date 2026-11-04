extends FrameBoardTestCase

# Neu, ohne TS-Vorlage (PRD Juwelier 9.3): Zeilen und Werte im Infokasten.
# Erwartete Werte: siehe `FrameBoardTestCase`.

# Infokasten


func test_an_item_in_the_frame_names_the_frame_and_its_bonus_in_the_tooltip() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(
		view_of(board, HAT).extra_tooltip_lines, ["Kupferner Keilrahmen: +10 %"] as Array[String]
	)


func test_an_item_in_a_full_frame_shows_plus_20_percent_full() -> void:
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(
		view_of(board, HAT).extra_tooltip_lines,
		["Kupferner Keilrahmen: +20 % (voll)"] as Array[String]
	)


func test_an_item_outside_the_frame_has_no_extra_tooltip_line() -> void:
	_start_with_a_frame_and_a_hat_in_the_storage()
	var board := build_board(GridLayouts.GridName.STORAGE)

	assert_true(view_of(board, STORAGE_HAT).extra_tooltip_lines.is_empty())


func test_the_values_in_the_tooltip_include_the_frame_bonus() -> void:
	# iron_hat gibt +5 Leben, im Rahmen +10 %: 5,5.
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_almost_eq(view_of(board, HAT)._item_stats.max_hp, 5.5, 0.0001)


func test_the_values_in_a_full_frame_include_both_bonuses() -> void:
	_start_with_the_frame_full()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_almost_eq(view_of(board, HAT)._item_stats.max_hp, 6.0, 0.0001)


func test_the_frame_tooltip_lists_the_bonuses_and_the_fill_level() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	assert_eq(
		view_of(board, FRAME).extra_tooltip_lines,
		(
			[
				"Bonusfelder: 9",
				"+10 % auf Items im Rahmen",
				"Voll: weitere +10 %",
				"4 / 9 belegt",
			]
			as Array[String]
		)
	)


func test_the_frame_tooltip_in_the_storage_says_it_works_only_in_the_active_grid() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.STORAGE)

	var lines := view_of(board, STORAGE_FRAME).extra_tooltip_lines

	assert_eq(lines.size(), 4)
	assert_eq(lines[3], "Wirkt nur im aktiven Inventar")
	assert_false("\n".join(lines).contains("belegt"))


func test_the_tooltip_shows_the_extra_lines_under_the_values() -> void:
	_start_with_hat_in_the_frame()
	var board := build_board(GridLayouts.GridName.ACTIVE)

	var text := _tooltip_text(view_of(board, HAT))

	assert_string_contains(text, "Kupferner Keilrahmen: +10 %")
