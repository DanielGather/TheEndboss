extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.2, Etappe 3): „Stab und Runen“ ist eine eigene Quelle der
# Spielerstärke. In die Stärke gehen nur die Faktoren des `StaffLoadout` ein (in der Simulation
# gemessen), nicht die Effekte der Runen selbst. Die Stärke ist DPS hoch Gewicht mal EHP hoch
# Gewicht: Ein Faktor f auf den Schaden pro Sekunde macht die Stärke f hoch `dps_weight`-mal so
# groß.

var _content: GameContent
var _config: PowerConfig
var _base: FinalStats


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_config = PowerConfig.new()
	_base = CharacterStats.compute_final_stats([], {}, _content)


func _loadout(dps_factor: float, ehp_factor: float = 1.0) -> StaffLoadout:
	var loadout := StaffLoadout.new()
	loadout.power_dps_factor = dps_factor
	loadout.power_ehp_factor = ehp_factor
	return loadout


func _power(loadout: StaffLoadout) -> float:
	var no_talents: Array[MasteryNodeDef] = []
	var no_nodes: Array[PassiveNode] = []
	return PlayerPower.measure_raw(
		_base,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		no_talents,
		no_nodes,
		loadout
	)


func _breakdown(loadout: StaffLoadout) -> PowerBreakdown:
	var no_talents: Array[MasteryNodeDef] = []
	var no_nodes: Array[PassiveNode] = []
	return PowerBreakdown.compute(
		_base,
		_base,
		_base,
		no_talents,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		no_nodes,
		loadout
	)


func test_the_factors_of_the_loadout_scale_the_power() -> void:
	var plain := _power(null)

	assert_almost_eq(_power(_loadout(1.0)), plain, 0.000001)
	assert_almost_eq(_power(_loadout(2.0)), plain * pow(2.0, _config.dps_weight), 0.000001)
	assert_almost_eq(
		_power(_loadout(2.0, 0.5)),
		plain * pow(2.0, _config.dps_weight) * pow(0.5, _config.ehp_weight),
		0.000001
	)


func test_the_effects_of_the_runes_do_not_count_twice() -> void:
	# Nur der gemessene Faktor zählt: Ein Aufbau mit Effekten, aber Faktor 1, ändert die Stärke nicht.
	var loadout := _loadout(1.0)
	var bonus := DamageBonusEffect.new()
	bonus.percent = 100.0
	loadout.effects = [bonus] as Array[AbilityUpgradeEffect]

	assert_almost_eq(_power(loadout), _power(null), 0.000001)


func test_without_a_loadout_the_source_has_no_share() -> void:
	var breakdown := _breakdown(null)

	assert_eq(breakdown.get_share(PowerBreakdown.Source.STAFF_RUNES), 0.0)
	assert_eq(breakdown.get_share(PowerBreakdown.Source.BASE), 1.0)


func test_a_loadout_alone_gets_everything_above_the_base_values() -> void:
	# Faktor 2,3 auf den Schaden pro Sekunde: Stärke × 2,3 hoch Gewicht; der Anteil der Grundwerte
	# ist ihr Kehrwert, den Rest bekommt die einzige Quelle.
	var breakdown := _breakdown(_loadout(2.3))
	var growth := pow(2.3, _config.dps_weight)

	assert_almost_eq(breakdown.get_growth_factor(), growth, 0.000001)
	assert_almost_eq(breakdown.get_share(PowerBreakdown.Source.BASE), 1.0 / growth, 0.000001)
	assert_almost_eq(
		breakdown.get_share(PowerBreakdown.Source.STAFF_RUNES), 1.0 - 1.0 / growth, 0.000001
	)
	for source: PowerBreakdown.Source in [
		PowerBreakdown.Source.GEAR,
		PowerBreakdown.Source.PASSIVE_TREE,
		PowerBreakdown.Source.TALENTS
	]:
		assert_eq(breakdown.get_share(source), 0.0)


func test_all_five_shares_add_up_to_one() -> void:
	var gear := CharacterStats.compute_final_stats([], {}, _content)
	gear.max_hp.total *= 2.0
	var no_talents: Array[MasteryNodeDef] = []
	var no_nodes: Array[PassiveNode] = []
	var breakdown := PowerBreakdown.compute(
		_base,
		gear,
		gear,
		no_talents,
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_config,
		no_nodes,
		_loadout(1.5)
	)

	var total := 0.0
	for source: PowerBreakdown.Source in PowerBreakdown.Source.values():
		total += breakdown.get_share(source)
	assert_almost_eq(total, 1.0, 0.000001)
	assert_gt(breakdown.get_share(PowerBreakdown.Source.STAFF_RUNES), 0.0)
	assert_gt(breakdown.get_share(PowerBreakdown.Source.GEAR), 0.0)
