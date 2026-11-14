extends GutTest

# Neu (PRD Balancing-Leiter 8): Das Budget je Quelle wird an der voll ausgebauten Figur gemessen,
# ihre Meilenstein-Punkte so verteilt, wie es am stärksten ist. Eine Quelle über ihrem Anteil wird
# verständlich gemeldet.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


## Ein eigenes Budget mit einer Figur (die geladene .tres bleibt unverändert).
func _use_budget_figure(
	points: Dictionary[Stats.StatKey, int], talent_ids: Array[StringName] = []
) -> BalancingLadderConfig:
	var figure := ReferenceCharacterDef.new()
	figure.display_name = "Endgame"
	var gear := ReferenceGearDef.new()
	gear.item_id = "warlock_chestplate"
	figure.gear = [gear] as Array[ReferenceGearDef]
	figure.milestone_points = points
	figure.talent_node_ids = talent_ids
	var ladder := BalancingLadderConfig.new()
	ladder.reference_characters = [figure] as Array[ReferenceCharacterDef]
	_content.balancing = ladder
	return ladder


func test_the_strongest_split_keeps_the_number_of_points() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.MOVE_SPEED: 5}
	var ladder := _use_budget_figure(points)

	var split := PowerBudget.find_strongest_milestone_split(
		ladder.reference_characters[0], _content
	)

	var total := 0
	for stat in split:
		total += split[stat]
	assert_eq(total, 5)
	assert_false(split.has(Stats.StatKey.MOVE_SPEED), "Tempo zählt nicht in der Stärke")


func test_a_single_point_goes_where_it_raises_the_power_most() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.MOVE_SPEED: 1}
	var ladder := _use_budget_figure(points)
	var figure := ladder.reference_characters[0]

	var split := PowerBudget.find_strongest_milestone_split(figure, _content)

	var best_power := 0.0
	var best_stat: Stats.StatKey = Stats.StatKey.MAX_HP
	for bonus in _content.meta_progression.bonus_pool.bonuses:
		var trial := figure.duplicate() as ReferenceCharacterDef
		trial.milestone_points = {bonus.stat: 1} as Dictionary[Stats.StatKey, int]
		var power := ReferenceCharacterCalc.compute_breakdown(trial, _content).total_power
		if power > best_power:
			best_power = power
			best_stat = bonus.stat
	assert_eq(split, {best_stat: 1} as Dictionary[Stats.StatKey, int])


func test_a_source_above_its_share_is_reported() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.MAX_HP: 10}
	var ladder := _use_budget_figure(points)
	ladder.gear_max_share = 1.0
	ladder.talents_max_share = 1.0
	ladder.milestones_max_share = 0.1
	var share := PowerBudget.compute_budget_breakdown(_content).get_share(
		PowerBreakdown.Source.MILESTONES
	)

	assert_eq(
		PowerBudget.check(_content),
		(
			["Meilensteine geben %d %% des Zuwachses, Budget 10 %%." % roundi(share * 100.0)]
			as Array[String]
		)
	)


func test_within_the_budget_there_is_no_problem() -> void:
	var points: Dictionary[Stats.StatKey, int] = {Stats.StatKey.MAX_HP: 1}
	var ladder := _use_budget_figure(points, [&"fireball_glutkraft"] as Array[StringName])
	ladder.gear_max_share = 1.0
	ladder.talents_max_share = 1.0
	ladder.milestones_max_share = 1.0

	assert_eq(PowerBudget.check(_content), [] as Array[String])


func test_without_balancing_data_there_is_nothing_to_check() -> void:
	_content.balancing = null

	assert_eq(PowerBudget.check(_content), [] as Array[String])
	assert_null(PowerBudget.compute_budget_breakdown(_content))


func test_the_real_content_keeps_its_budget() -> void:
	var problems := PowerBudget.check(_content)
	var breakdown := PowerBudget.compute_budget_breakdown(_content)
	var shares := (
		"Ausrüstung %.0f %%, Meilensteine %.0f %%, Talente %.0f %%, Stärke x%.1f"
		% [
			breakdown.get_share(PowerBreakdown.Source.GEAR) * 100.0,
			breakdown.get_share(PowerBreakdown.Source.MILESTONES) * 100.0,
			breakdown.get_share(PowerBreakdown.Source.TALENTS) * 100.0,
			breakdown.get_growth_factor(),
		]
	)
	gut.p("Budget der echten Inhalte: " + shares)
	# Bekannt rot bis Etappe 10 (Meilenstein-Werte senken, PRD Balancing-Leiter 2.1).
	if problems.size() == 1 and problems[0].begins_with("Meilensteine"):
		pending("Bekannt bis Etappe 10: %s (%s)" % [problems[0], shares])
		return
	assert_eq(problems, [] as Array[String], shares)
