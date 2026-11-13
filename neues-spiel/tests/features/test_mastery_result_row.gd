extends GutTest

# Neu (PRD Feuerball-Talentbaum 8.1): die Zeilen des Talentbaums auf den Ergebnis-Bildschirmen.
# Baum aus `MasteryFixture` (Rang 1 ab 200 Kills).

const MasteryResultRowScene = preload("res://src/features/talents/mastery_result_row.tscn")


func _build_row() -> MasteryResultRow:
	return add_child_autofree(MasteryResultRowScene.instantiate()) as MasteryResultRow


func _report(kills_before: int, kills_after: int) -> MasteryRunReport:
	var tree := MasteryFixture.build_tree()
	tree.display_name = "Feuerball"
	return MasteryRunReport.create(tree, kills_before, kills_after)


func test_without_a_report_the_row_is_hidden() -> void:
	var row := _build_row()

	row.show_report(null)

	assert_false(row.visible)


func test_the_row_shows_the_kills_of_the_run_and_the_total() -> void:
	var row := _build_row()

	row.show_report(_report(1000, 2234))

	assert_true(row.visible)
	assert_eq((row.get_node("%KillsLabel") as Label).text, "Feuerball-Kills: +1.234 (gesamt 2.234)")
	assert_false((row.get_node("%RankLabel") as Label).visible)
	assert_false((row.get_node("%TalentsButton") as Button).visible)


func test_a_new_rank_is_highlighted_with_a_button_to_the_talents() -> void:
	var row := _build_row()
	watch_signals(row)

	row.show_report(_report(150, 210))
	(row.get_node("%TalentsButton") as Button).pressed.emit()

	assert_true((row.get_node("%RankLabel") as Label).visible)
	assert_eq((row.get_node("%RankLabel") as Label).text, "Neuer Rang verfügbar: Rang 1!")
	assert_eq((row.get_node("%TalentsButton") as Button).text, "Zu den Talenten")
	assert_signal_emitted(row, "talents_requested")
