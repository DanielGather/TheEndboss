extends GutTest

# Neu (PRD Balancing-Leiter 5.2): Die Spielerstärke wird nach Quelle aufgeteilt. Die Grundwerte
# bekommen Power der Grundwerte ÷ Power am Ende (Härtung, 18.11.2026), den Rest teilen Ausrüstung,
# Passivbaum und Talente logarithmisch in fester Reihenfolge; alle Anteile ergeben zusammen 1.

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
	gear: FinalStats,
	full: FinalStats,
	talent_nodes: Array[MasteryNodeDef] = [],
	passive_nodes: Array[PassiveNode] = []
) -> PowerBreakdown:
	return PowerBreakdown.compute(
		_base,
		gear,
		full,
		talent_nodes,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		passive_nodes
	)


func _sum_of_shares(breakdown: PowerBreakdown) -> float:
	var total := 0.0
	for source: PowerBreakdown.Source in PowerBreakdown.Source.values():
		total += breakdown.get_share(source)
	return total


func test_without_any_source_the_base_has_everything() -> void:
	var breakdown := _compute(_base, _base)

	assert_eq(breakdown.get_growth_factor(), 1.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.BASE), 1.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.GEAR), 0.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE), 0.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.TALENTS), 0.0)


func test_a_single_source_shares_the_power_with_the_base() -> void:
	var gear := _with_hp(400.0)

	var breakdown := _compute(gear, gear)

	# EHP mal 4 bei Gewicht 0,5: Power mal 2. Die Grundwerte haben die Hälfte, die Ausrüstung den
	# Rest.
	assert_almost_eq(breakdown.get_growth_factor(), 2.0, 0.0001)
	assert_almost_eq(breakdown.get_share(PowerBreakdown.Source.BASE), 0.5, 0.0001)
	assert_almost_eq(breakdown.get_share(PowerBreakdown.Source.GEAR), 0.5, 0.0001)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE), 0.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.TALENTS), 0.0)


func test_the_shares_are_logarithmic_and_add_up_to_one() -> void:
	# Ausrüstung: EHP mal 4 (Power mal 2); Passivbaum: EHP noch mal 4 (Power mal 2); Talente: DPS
	# mal 4 (Power mal 2). Power mal 8: Die Grundwerte haben 1/8, jede Quelle verdoppelt und
	# bekommt ein Drittel vom Rest (7/24).
	var nodes: Array[MasteryNodeDef] = [_talent(4.0)]
	var breakdown := _compute(_with_hp(400.0), _with_hp(1600.0), nodes)

	assert_almost_eq(breakdown.get_growth_factor(), 8.0, 0.0001)
	assert_almost_eq(breakdown.get_share(PowerBreakdown.Source.BASE), 1.0 / 8.0, 0.0001)
	for source: PowerBreakdown.Source in [
		PowerBreakdown.Source.GEAR,
		PowerBreakdown.Source.PASSIVE_TREE,
		PowerBreakdown.Source.TALENTS
	]:
		assert_almost_eq(breakdown.get_share(source), 7.0 / 24.0, 0.0001)
	assert_almost_eq(_sum_of_shares(breakdown), 1.0, 0.0001)


func test_the_passive_tree_is_measured_from_the_stats_with_gear() -> void:
	var gear := _with_hp(400.0)

	var breakdown := _compute(gear, _with_hp(800.0))

	assert_gt(breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE), 0.0)
	assert_almost_eq(_sum_of_shares(breakdown), 1.0, 0.0001)


func test_a_keystone_counts_to_the_passive_tree_not_to_the_talents() -> void:
	# Härtung (18.11.2026): Der Schlüsselknoten der Test-Gruppe "fire" gibt einen Feuerball mehr
	# (DPS mal 4 mit dem Faktor 2, Power mal 2), ohne Ausrüstung und ohne Talente.
	var config := PassiveTreeFixture.build_config()
	config.keystones[0].bonus.power_dps_factor = 2.0
	var keystone := PassiveTree.build(config).find_node("keystone:doppelfeuer")

	var breakdown := _compute(
		_base, _base, [] as Array[MasteryNodeDef], [keystone] as Array[PassiveNode]
	)

	assert_almost_eq(breakdown.get_growth_factor(), 2.0, 0.0001)
	assert_almost_eq(breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE), 0.5, 0.0001)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.TALENTS), 0.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.GEAR), 0.0)
