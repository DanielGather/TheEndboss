extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.5, Etappe 7): Sektor-Schwellen. Gezählt werden die vergebenen
# Knoten nach ihrem Sektor, ein Knoten einer Mischzone zählt für beide Sektoren halb (in halben
# Punkten gerechnet). Ab 10, 20 und 30 Punkten gibt es den Bonus der Stufe; es gilt nur die höchste
# erreichte.


func _node(zone: PassiveZone.Zone, kind: PassiveNode.Kind = PassiveNode.Kind.SMALL) -> PassiveNode:
	var node := PassiveNode.new()
	node.zone = zone
	node.kind = kind
	return node


func _nodes(zone: PassiveZone.Zone, count: int) -> Array[PassiveNode]:
	var nodes: Array[PassiveNode] = []
	for index in count:
		nodes.append(_node(zone))
	return nodes


func _threshold(zone: PassiveZone.Zone, points: int, percent: float) -> PassiveZoneThresholdDef:
	var threshold := PassiveZoneThresholdDef.new()
	threshold.zone = zone
	threshold.min_points = points
	threshold.bonus = PassiveNodeBonus.new()
	threshold.bonus.percent_stats = StatBlock.new()
	threshold.bonus.percent_stats.attack_damage = percent
	return threshold


func _config() -> PassiveTreeConfig:
	var config := PassiveTreeConfig.new()
	config.zone_thresholds = (
		[
			_threshold(PassiveZone.Zone.DESTRUCTION, 10, 0.03),
			_threshold(PassiveZone.Zone.DESTRUCTION, 20, 0.06),
			_threshold(PassiveZone.Zone.DESTRUCTION, 30, 0.1),
		]
		as Array[PassiveZoneThresholdDef]
	)
	return config


func test_a_main_zone_node_counts_one_point_and_a_mixed_one_half_for_both() -> void:
	var nodes := _nodes(PassiveZone.Zone.DESTRUCTION, 3)
	nodes.append(_node(PassiveZone.Zone.DESTRUCTION_AGILITY))
	nodes.append(_node(PassiveZone.Zone.RESILIENCE_DESTRUCTION))
	nodes.append(_node(PassiveZone.Zone.DESTRUCTION, PassiveNode.Kind.START))

	var half_points := PassiveZoneThresholds.count_half_points(nodes)

	assert_eq(
		half_points[PassiveZone.Zone.DESTRUCTION], 8, "3 ganze und 2 halbe Punkte, ohne Start"
	)
	assert_eq(half_points[PassiveZone.Zone.AGILITY], 1)
	assert_eq(half_points[PassiveZone.Zone.RESILIENCE], 1)


func test_below_ten_points_there_is_no_bonus() -> void:
	var nodes := _nodes(PassiveZone.Zone.DESTRUCTION, 9)
	nodes.append(_node(PassiveZone.Zone.DESTRUCTION_AGILITY))

	assert_eq(PassiveZoneThresholds.collect_bonuses(_config(), nodes), [], "9,5 Punkte")


func test_two_mixed_nodes_make_a_full_point() -> void:
	var nodes := _nodes(PassiveZone.Zone.DESTRUCTION, 9)
	nodes.append(_node(PassiveZone.Zone.DESTRUCTION_AGILITY))
	nodes.append(_node(PassiveZone.Zone.RESILIENCE_DESTRUCTION))

	var bonuses := PassiveZoneThresholds.collect_bonuses(_config(), nodes)

	assert_eq(bonuses.size(), 1)
	assert_almost_eq(bonuses[0].get_percent_stats().attack_damage, 0.03, 0.0001)


func test_only_the_highest_reached_step_counts() -> void:
	var bonuses := PassiveZoneThresholds.collect_bonuses(
		_config(), _nodes(PassiveZone.Zone.DESTRUCTION, 25)
	)

	assert_eq(bonuses.size(), 1)
	assert_almost_eq(bonuses[0].get_percent_stats().attack_damage, 0.06, 0.0001)


func test_the_real_tree_has_three_steps_per_main_sector() -> void:
	var config := SpecializationFixture.load_config()

	var thirty := (
		PassiveZoneThresholds
		. get_reached(
			config,
			(
				{
					PassiveZone.Zone.DESTRUCTION: 60,
					PassiveZone.Zone.AGILITY: 40,
					PassiveZone.Zone.RESILIENCE: 19,
				}
				as Dictionary[PassiveZone.Zone, int]
			)
		)
	)

	assert_eq(config.zone_thresholds.size(), 9)
	assert_eq(thirty[PassiveZone.Zone.DESTRUCTION].min_points, 30)
	assert_eq(thirty[PassiveZone.Zone.AGILITY].min_points, 20)
	assert_false(thirty.has(PassiveZone.Zone.RESILIENCE), "9,5 Punkte reichen nicht")
	assert_almost_eq(
		thirty[PassiveZone.Zone.DESTRUCTION].bonus.get_percent_stats().attack_damage, 0.1, 0.0001
	)
	assert_almost_eq(
		thirty[PassiveZone.Zone.AGILITY].bonus.get_stats().cooldown_reduction, 0.04, 0.0001
	)
