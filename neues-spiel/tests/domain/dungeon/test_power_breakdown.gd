extends GutTest

# Neu (PRD Balancing-Leiter 5.2): Die Spielerstärke wird nach Quelle aufgeteilt (Ausrüstung,
# Passivbaum, Talente), logarithmisch in fester Reihenfolge; die Anteile ergeben zusammen 1.

var _content: GameContent
var _config: PowerConfig
var _base: FinalStats


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_config = PowerConfig.new()
	_base = CharacterStats.compute_final_stats([], {}, _content)


## Die Grundwerte mit diesem Leben.
func _with_hp(max_hp: float) -> FinalStats:
	var changed := CharacterStats.compute_final_stats([], {}, _content)
	changed.max_hp.total = max_hp
	return changed


func _talent(dps_factor: float) -> MasteryNodeDef:
	var node := MasteryFixture.build_node(&"a", 0.0)
	node.power_dps_factor = dps_factor
	return node


func _compute(
	gear: FinalStats, full: FinalStats, talent_nodes: Array[MasteryNodeDef] = []
) -> PowerBreakdown:
	return PowerBreakdown.compute(
		_base,
		gear,
		full,
		talent_nodes,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config
	)


func test_without_any_source_every_share_is_zero() -> void:
	var breakdown := _compute(_base, _base)

	assert_eq(breakdown.get_growth_factor(), 1.0)
	for source: PowerBreakdown.Source in PowerBreakdown.Source.values():
		assert_eq(breakdown.get_share(source), 0.0)


func test_a_single_source_has_the_whole_growth() -> void:
	var gear := _with_hp(400.0)

	var breakdown := _compute(gear, gear)

	assert_almost_eq(breakdown.get_share(PowerBreakdown.Source.GEAR), 1.0, 0.0001)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE), 0.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.TALENTS), 0.0)
	# EHP mal 4 bei Gewicht 0,5: Power mal 2.
	assert_almost_eq(breakdown.get_growth_factor(), 2.0, 0.0001)


func test_the_shares_are_logarithmic_and_add_up_to_one() -> void:
	# Ausrüstung: EHP mal 4 (Power mal 2); Passivbaum: EHP noch mal 4 (Power mal 2); Talente: DPS
	# mal 4 (Power mal 2). Jede Quelle verdoppelt, jede bekommt ein Drittel.
	var nodes: Array[MasteryNodeDef] = [_talent(4.0)]
	var breakdown := _compute(_with_hp(400.0), _with_hp(1600.0), nodes)

	for source: PowerBreakdown.Source in PowerBreakdown.Source.values():
		assert_almost_eq(breakdown.get_share(source), 1.0 / 3.0, 0.0001)
	assert_almost_eq(breakdown.get_growth_factor(), 8.0, 0.0001)


func test_the_passive_tree_is_measured_from_the_stats_with_gear() -> void:
	var gear := _with_hp(400.0)

	var breakdown := _compute(gear, _with_hp(800.0))

	assert_gt(breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE), 0.0)
	assert_almost_eq(
		(
			breakdown.get_share(PowerBreakdown.Source.GEAR)
			+ breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE)
		),
		1.0,
		0.0001
	)
