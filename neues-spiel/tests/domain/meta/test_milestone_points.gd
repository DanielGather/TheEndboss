extends GutTest

# Neu (PRD Account-Meilensteine 6.1): Verteilen geht nur mit freiem Punkt und nur in einen Bonus aus
# dem Pool, Zurücknehmen nur aus einem Bonus mit Punkten. Echte Config: 10 Kills = 1 Punkt.

var _config: MetaProgressionConfig = (
	load("res://src/config/meta/meta_progression_config.tres") as MetaProgressionConfig
)


func test_a_free_point_goes_into_the_bonus() -> void:
	var plan := MilestonePoints.plan_invest(
		MetaProgressionState.create(10), _config, Stats.StatKey.MOVE_SPEED
	)

	assert_true(plan.is_ok)
	assert_eq((plan as MilestonePointPlan).state.get_invested(Stats.StatKey.MOVE_SPEED), 1)


func test_the_failures_name_their_code() -> void:
	var empty := MetaProgressionState.create(10)

	assert_eq(
		(
			MilestonePoints
			. plan_invest(MetaProgressionState.create(9), _config, Stats.StatKey.MAX_HP)
			. code
		),
		ErrorCodes.MILESTONE_NO_POINTS
	)
	assert_eq(
		MilestonePoints.plan_withdraw(empty, _config, Stats.StatKey.MAX_HP).code,
		ErrorCodes.MILESTONE_NOTHING_INVESTED
	)
	assert_eq(
		MilestonePoints.plan_invest(empty, _config, Stats.StatKey.COOLDOWN_REDUCTION).code,
		ErrorCodes.MILESTONE_UNKNOWN_BONUS
	)
