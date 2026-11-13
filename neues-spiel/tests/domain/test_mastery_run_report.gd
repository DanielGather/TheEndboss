extends GutTest

# Neu (PRD Feuerball-Talentbaum 8.1): was ein Lauf zum Talentbaum beigetragen hat. Baum aus
# `MasteryFixture` (Rang 1 ab 200, Rang 2 ab 1000).


func test_the_report_counts_the_kills_of_the_run_and_the_total() -> void:
	var report := MasteryRunReport.create(MasteryFixture.build_tree(), 100, 150)

	assert_eq(report.kills_gained, 50)
	assert_eq(report.total_kills, 150)
	assert_eq(report.new_rank, 0)
	assert_false(report.has_new_rank())


func test_crossing_a_threshold_reports_the_new_rank() -> void:
	var report := MasteryRunReport.create(MasteryFixture.build_tree(), 190, 210)

	assert_eq(report.new_rank, 1)
	assert_true(report.has_new_rank())


func test_crossing_two_thresholds_reports_the_highest() -> void:
	assert_eq(MasteryRunReport.create(MasteryFixture.build_tree(), 0, 1000).new_rank, 2)


func test_a_threshold_reached_before_the_run_is_not_new() -> void:
	assert_eq(MasteryRunReport.create(MasteryFixture.build_tree(), 200, 260).new_rank, 0)
