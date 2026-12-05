extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.1, Etappe 5): die sieben neuen Cluster des äußeren Rings mit
# den Startwerten aus dem PRD. Kleine Knoten bekommen ihre Varianten reihum; der große Knoten gibt
# das Mehrfache. Elementschaden über `DamageBonusEffect` mit Tag-Filter, Schaden nach Art des Ziels
# über `TargetKindDamageRule`, Schock-Dauer über `ConditionBoostRule`, das Aufladen der Barriere
# über `BarrierRechargeRule`. Die Sektoren: Zerstörung 2, Gewandtheit 1, Beständigkeit 1,
# Mischzonen 3.

const REAL_PATH: String = "res://src/config/meta/passive_tree.tres"
const TOLERANCE: float = 0.0001
const NORMAL: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.NORMAL
const ELITE: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.ELITE
const BOSS: TargetKindDamageRule.TargetKind = TargetKindDamageRule.TargetKind.BOSS

var _config: PassiveTreeConfig
var _tree: PassiveTree


func before_all() -> void:
	_config = load(REAL_PATH) as PassiveTreeConfig
	_tree = PassiveTree.build(_config)


func _node(node_id: String) -> PassiveNode:
	return _tree.find_node(node_id)


## Der Zuschlag eines `DamageBonusEffect` am Knoten für dieses Tag (0, wenn keiner).
func _element_bonus(node: PassiveNode, tag: AbilityTag.Tag) -> float:
	var percent := 0.0
	for effect in node.effects:
		var damage := effect as DamageBonusEffect
		if damage != null and damage.affected_tags == tag:
			percent += damage.percent
	return percent


func _rules_of(node: PassiveNode) -> CharacterRules:
	return CharacterRules.create(node.rules)


func test_the_seven_clusters_lie_in_the_outer_ring_in_their_sectors() -> void:
	var expected: Dictionary[StringName, PassiveZone.Zone] = {
		&"raureif": PassiveZone.Zone.AGILITY,
		&"gewitter": PassiveZone.Zone.DESTRUCTION_AGILITY,
		&"siechtum": PassiveZone.Zone.RESILIENCE_DESTRUCTION,
		&"weitblick": PassiveZone.Zone.DESTRUCTION,
		&"grosswild": PassiveZone.Zone.DESTRUCTION,
		&"schwarmbrecher": PassiveZone.Zone.AGILITY_RESILIENCE,
		&"schutzwall": PassiveZone.Zone.RESILIENCE,
	}
	for cluster_id in expected:
		var cluster := _config.find_cluster(cluster_id)
		assert_not_null(cluster, cluster_id)
		if cluster == null:
			continue
		assert_eq(cluster.ring, 3, cluster_id)
		assert_eq(cluster.zone, expected[cluster_id], cluster_id)
		assert_eq(cluster.small_node_count, 6, cluster_id)
		assert_eq(cluster.notable.validate(), [] as Array[String], cluster_id)


func test_the_names_of_the_large_nodes() -> void:
	var expected: Dictionary[StringName, String] = {
		&"raureif": "Raureif",
		&"gewitter": "Gewitter",
		&"siechtum": "Siechtum",
		&"weitblick": "Weitblick",
		&"grosswild": "Großwild",
		&"schwarmbrecher": "Schwarmbrecher",
		&"schutzwall": "Schutzwall",
	}
	for cluster_id in expected:
		assert_eq(_config.find_cluster(cluster_id).notable_name, expected[cluster_id])


func test_raureif_gives_frost_damage_and_status_power() -> void:
	assert_almost_eq(_element_bonus(_node("raureif:small:0"), AbilityTag.Tag.FROST), 1.0, TOLERANCE)
	assert_almost_eq(_node("raureif:small:1").stats.status_power, 0.01, TOLERANCE)
	var notable := _node("raureif:notable")
	assert_almost_eq(_element_bonus(notable, AbilityTag.Tag.FROST), 5.0, TOLERANCE)
	assert_almost_eq(notable.stats.status_power, 0.05, TOLERANCE)


func test_gewitter_gives_lightning_damage_and_a_longer_shock() -> void:
	assert_almost_eq(
		_element_bonus(_node("gewitter:small:0"), AbilityTag.Tag.LIGHTNING), 1.0, TOLERANCE
	)
	var shock := StatusParams.new()
	shock.element = Element.Kind.LIGHTNING
	_rules_of(_node("gewitter:small:1")).boost_status(shock)
	assert_almost_eq(shock.duration_factor, 1.02, TOLERANCE, "Schock hält 2 % länger")

	var notable := _node("gewitter:notable")
	var notable_shock := StatusParams.new()
	notable_shock.element = Element.Kind.LIGHTNING
	_rules_of(notable).boost_status(notable_shock)
	assert_almost_eq(_element_bonus(notable, AbilityTag.Tag.LIGHTNING), 5.0, TOLERANCE)
	assert_almost_eq(notable_shock.duration_factor, 1.1, TOLERANCE, "Schock hält 10 % länger")


func test_siechtum_and_weitblick_give_status_power_and_area() -> void:
	assert_almost_eq(_node("siechtum:small:0").stats.status_power, 0.015, TOLERANCE)
	assert_almost_eq(_node("siechtum:notable").stats.status_power, 0.08, TOLERANCE)
	assert_almost_eq(_node("weitblick:small:3").stats.area_of_effect, 0.01, TOLERANCE)
	assert_almost_eq(_node("weitblick:notable").stats.area_of_effect, 0.06, TOLERANCE)


func test_grosswild_and_schwarmbrecher_hit_their_kind_of_target_harder() -> void:
	var big := _rules_of(_node("grosswild:small:0"))
	var big_notable := _rules_of(_node("grosswild:notable"))
	var swarm := _rules_of(_node("schwarmbrecher:small:0"))
	var swarm_notable := _rules_of(_node("schwarmbrecher:notable"))

	assert_almost_eq(big.get_hit_damage_factor(1.0, false, ELITE), 1.01, TOLERANCE)
	assert_almost_eq(big.get_hit_damage_factor(1.0, false, BOSS), 1.01, TOLERANCE)
	assert_almost_eq(big.get_hit_damage_factor(1.0, false, NORMAL), 1.0, TOLERANCE)
	assert_almost_eq(big_notable.get_hit_damage_factor(1.0, false, BOSS), 1.06, TOLERANCE)
	assert_almost_eq(swarm.get_hit_damage_factor(1.0, false, NORMAL), 1.01, TOLERANCE)
	assert_almost_eq(swarm.get_hit_damage_factor(1.0, false, ELITE), 1.0, TOLERANCE)
	assert_almost_eq(swarm_notable.get_hit_damage_factor(1.0, false, NORMAL), 1.06, TOLERANCE)


func test_schutzwall_gives_barrier_and_a_faster_recharge() -> void:
	assert_almost_eq(_node("schutzwall:small:2").stats.barrier, 1.0, TOLERANCE)
	var notable := _node("schutzwall:notable")
	assert_almost_eq(notable.stats.barrier, 6.0, TOLERANCE)
	assert_almost_eq(_rules_of(notable).get_barrier_recharge_factor(), 1.1, TOLERANCE)


func test_every_node_with_an_effect_or_rule_names_what_it_does() -> void:
	for node in _tree.get_nodes():
		if node.effects.is_empty() and node.rules.is_empty():
			continue
		assert_false(node.description.strip_edges().is_empty(), node.id)


func test_the_new_clusters_do_not_count_for_the_measured_power() -> void:
	# PRD 5.7: Stärke-Faktoren bleiben 1, damit die gemessene Stärke unverändert bleibt.
	for cluster_id: StringName in [
		&"raureif",
		&"gewitter",
		&"siechtum",
		&"weitblick",
		&"grosswild",
		&"schwarmbrecher",
		&"schutzwall"
	]:
		var cluster := _config.find_cluster(cluster_id)
		var bonuses: Array[PassiveNodeBonus] = [cluster.notable]
		bonuses.append_array(cluster.small_variants)
		for bonus in bonuses:
			assert_eq(bonus.power_dps_factor, 1.0, cluster_id)
			assert_eq(bonus.power_ehp_factor, 1.0, cluster_id)
