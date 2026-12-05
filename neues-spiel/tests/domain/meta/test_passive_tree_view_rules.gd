extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.4/5.5/5.9, Etappe 8): Was die Baum-Ansicht über
# Meisterschaften und Sektor-Schwellen wissen muss. Ein vergebener großer Knoten, dessen Thema noch
# keine Wahl hat, bekommt ein Zeichen; der Zähler am Außenrand nennt die nächste Schwelle; die
# Wert-Vorschau nennt die Schwellen, die ein Weg neu erreicht. Erwartete Werte aus
# passive_tree.tres (Zerstörung ab 10/20/30 Punkten).

var _config: PassiveTreeConfig
var _tree: PassiveTree


func before_all() -> void:
	_config = SpecializationFixture.load_config()
	_tree = PassiveTree.build(_config)


func _nodes(zone: PassiveZone.Zone, count: int) -> Array[PassiveNode]:
	var nodes: Array[PassiveNode] = []
	for index in count:
		var node := PassiveNode.create(
			"n%d" % index, PassiveNode.Kind.SMALL, "", Vector2.ZERO, null
		)
		node.zone = zone
		nodes.append(node)
	return nodes


func _threshold(zone: PassiveZone.Zone, min_points: int) -> PassiveZoneThresholdDef:
	for threshold in _config.zone_thresholds:
		if threshold.zone == zone and threshold.min_points == min_points:
			return threshold
	return null


func test_an_allocated_notable_without_a_choice_is_pending() -> void:
	var allocated := SpecializationFixture.path_to(_tree, ["glut:notable"] as Array[String])

	var pending := PassiveSpecializations.get_pending_notable_ids(
		_config, allocated, {} as Dictionary[String, String]
	)

	assert_eq(pending, PackedStringArray(["glut:notable"]))


func test_a_chosen_theme_has_no_pending_notable() -> void:
	var allocated := SpecializationFixture.path_to(_tree, ["glut:notable"] as Array[String])

	var pending := PassiveSpecializations.get_pending_notable_ids(
		_config, allocated, {"angriff": "wuchtwurf"} as Dictionary[String, String]
	)

	assert_eq(pending, PackedStringArray())


func test_an_unknown_choice_counts_as_none() -> void:
	var allocated := SpecializationFixture.path_to(_tree, ["glut:notable"] as Array[String])

	var pending := PassiveSpecializations.get_pending_notable_ids(
		_config, allocated, {"angriff": "gibt_es_nicht"} as Dictionary[String, String]
	)

	assert_eq(pending, PackedStringArray(["glut:notable"]))


func test_the_next_threshold_is_the_lowest_not_reached() -> void:
	var zone := PassiveZone.Zone.DESTRUCTION

	assert_eq(PassiveZoneThresholds.get_next(_config, zone, 0), _threshold(zone, 10))
	assert_eq(PassiveZoneThresholds.get_next(_config, zone, 19), _threshold(zone, 10))
	assert_eq(PassiveZoneThresholds.get_next(_config, zone, 20), _threshold(zone, 20))
	assert_null(PassiveZoneThresholds.get_next(_config, zone, 60), "alle drei erreicht")


func test_a_path_over_ten_points_newly_reaches_the_first_threshold() -> void:
	var before := _nodes(PassiveZone.Zone.DESTRUCTION, 9)
	var after := _nodes(PassiveZone.Zone.DESTRUCTION, 10)

	var reached := PassiveZoneThresholds.get_newly_reached(_config, before, after)

	assert_eq(reached, [_threshold(PassiveZone.Zone.DESTRUCTION, 10)])


func test_a_path_inside_one_step_reaches_nothing_new() -> void:
	var before := _nodes(PassiveZone.Zone.RESILIENCE, 11)
	var after := _nodes(PassiveZone.Zone.RESILIENCE, 15)

	assert_eq(PassiveZoneThresholds.get_newly_reached(_config, before, after), [])


func test_mixed_zone_nodes_count_half_for_the_new_threshold() -> void:
	# 9 Punkte Gewandtheit plus zwei Knoten der Mischzone Gewandtheit/Beständigkeit = 10 Punkte.
	var before := _nodes(PassiveZone.Zone.AGILITY, 9)
	var after: Array[PassiveNode] = before.duplicate()
	after.append_array(_nodes(PassiveZone.Zone.AGILITY_RESILIENCE, 2))

	var reached := PassiveZoneThresholds.get_newly_reached(_config, before, after)

	assert_eq(reached, [_threshold(PassiveZone.Zone.AGILITY, 10)])
