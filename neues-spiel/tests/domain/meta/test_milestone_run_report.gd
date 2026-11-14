extends GutTest

# Neu (PRD Account-Meilensteine 6.2): Der Bericht eines Laufs nennt die dabei erreichten
# Meilensteine, den höchsten davon, ihre Punkte und die freien Punkte danach. Meilensteine im Test:
# 10 Kills 1 Punkt, 50 Kills 1 Punkt, 200 Kills 2 Punkte.


func _config() -> MilestoneConfig:
	var config := MilestoneConfig.new()
	for entry: Array[int] in [[10, 1], [50, 1], [200, 2]] as Array[Array]:
		var milestone := MilestoneDef.new()
		milestone.required_kills = entry[0]
		milestone.points_awarded = entry[1]
		config.milestones.append(milestone)
	return config


func test_a_run_without_a_new_milestone_reports_none() -> void:
	var report := MilestoneRunReport.create(_config(), 11, 40, 1)

	assert_false(report.has_new_milestone())
	assert_eq(report.points_gained, 0)


func test_one_reached_milestone_names_its_threshold() -> void:
	var report := MilestoneRunReport.create(_config(), 40, 60, 2)

	assert_eq(report.milestones_reached, 1)
	assert_eq(report.highest_reached_kills, 50)
	assert_eq(report.points_gained, 1)
	assert_eq(report.available_points, 2)


func test_several_milestones_in_one_run_are_summed_up() -> void:
	var report := MilestoneRunReport.create(_config(), 5, 300, 4)

	assert_eq(report.milestones_reached, 3)
	assert_eq(report.highest_reached_kills, 200)
	assert_eq(report.points_gained, 4)
