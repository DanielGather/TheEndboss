extends GutTest

# Neu (PRD Account-Meilensteine 6.2): der Hinweis am Lauf- und Kampfende. Ein Meilenstein nennt
# seine Schwelle, mehrere werden zusammengefasst; ohne neuen Meilenstein bleibt er unsichtbar.

const RowScene = preload("res://src/features/profile/milestone_result_row.tscn")


func _report(reached: int, highest: int, available: int) -> MilestoneRunReport:
	var report := MilestoneRunReport.new()
	report.milestones_reached = reached
	report.highest_reached_kills = highest
	report.available_points = available
	return report


func _row() -> MilestoneResultRow:
	return add_child_autofree(RowScene.instantiate()) as MilestoneResultRow


func _message(row: MilestoneResultRow) -> String:
	return (row.get_node("%MilestoneMessageLabel") as Label).text


func test_without_a_report_or_a_new_milestone_the_row_is_hidden() -> void:
	var row := _row()

	row.show_report(null)
	assert_false(row.visible)
	row.show_report(_report(0, 0, 3))
	assert_false(row.visible)


func test_one_milestone_names_its_threshold_and_the_free_points() -> void:
	var row := _row()

	row.show_report(_report(1, 10000, 3))

	assert_true(row.visible)
	assert_eq(_message(row), "Meilenstein erreicht: 10.000 Kills – freie Punkte: 3")
	assert_eq((row.get_node("%MilestonesButton") as Button).text, "Zu den Meilensteinen")


func test_several_milestones_are_summed_up() -> void:
	var row := _row()

	row.show_report(_report(2, 50, 5))

	assert_eq(_message(row), "2 Meilensteine erreicht – freie Punkte: 5")


func test_the_button_asks_for_the_milestones() -> void:
	var row := _row()
	watch_signals(row)

	(row.get_node("%MilestonesButton") as Button).pressed.emit()

	assert_signal_emitted(row, "milestones_requested")
