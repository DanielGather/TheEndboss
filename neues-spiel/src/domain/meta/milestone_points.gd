class_name MilestonePoints
extends RefCounted
## Punkte verteilen und zurücknehmen (PRD Account-Meilensteine 4.4, 6.1): Ein Punkt geht nur in
## einen Bonus aus dem Pool und nur, wenn einer frei ist; zurücknehmen geht nur aus einem Bonus mit
## Punkten und gibt ihn sofort frei, kostenlos. Entscheidet nur (`plan_*`), ausführen tut der
## `GameState`.


## Einen Punkt in den Bonus dieses Werts legen.
static func plan_invest(
	state: MetaProgressionState, config: MetaProgressionConfig, stat: Stats.StatKey
) -> Outcome:
	var unknown := _check_known(config, stat)
	if not unknown.is_ok:
		return unknown
	if MilestoneCalc.get_available_points(state, config.milestones) <= 0:
		return Outcome.failure(
			ErrorCodes.MILESTONE_NO_POINTS, "Es ist kein Meilenstein-Punkt frei."
		)
	return MilestonePointPlan.create(state.with_invested(stat, state.get_invested(stat) + 1))


## Einen Punkt aus dem Bonus dieses Werts zurücknehmen (er ist danach wieder frei).
static func plan_withdraw(
	state: MetaProgressionState, config: MetaProgressionConfig, stat: Stats.StatKey
) -> Outcome:
	var unknown := _check_known(config, stat)
	if not unknown.is_ok:
		return unknown
	if state.get_invested(stat) <= 0:
		return Outcome.failure(
			ErrorCodes.MILESTONE_NOTHING_INVESTED,
			"In %s steckt kein Punkt." % config.bonus_pool.get_bonus(stat).display_name
		)
	return MilestonePointPlan.create(state.with_invested(stat, state.get_invested(stat) - 1))


static func _check_known(config: MetaProgressionConfig, stat: Stats.StatKey) -> Outcome:
	if config.bonus_pool.get_bonus(stat) == null:
		return Outcome.failure(
			ErrorCodes.MILESTONE_UNKNOWN_BONUS,
			"Für %s gibt es keinen Meilenstein-Bonus." % Stats.get_key_name(stat)
		)
	return Outcome.success()
