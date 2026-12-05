extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.9, Etappe 7): Cluster „Gefolge“ im äußeren Ring
# (Sektor Beständigkeit und Zerstörung, Thema Angriff) mit dem Schlüsselknoten Herdenführer.
# Kleine Knoten +1 % Schaden der Begleiter, großer Knoten +6 % und 10 % schnellerer Angriff. Die
# Effekte passen nur zu Begleitern: Sie erreichen die Glutgeister im Dungeon und im Boss-Kampf, den
# Feuerball nie (die gemessene Stärke bleibt gleich).

const TREE_PATH: String = "res://src/config/meta/passive_tree.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: PassiveTreeConfig
var _tree: PassiveTree


func before_all() -> void:
	_config = load(TREE_PATH) as PassiveTreeConfig
	_tree = PassiveTree.build(_config)


func _companion_damage(bonus: PassiveNodeBonus) -> float:
	var percent := 0.0
	for effect in bonus.effects:
		if effect is DamageBonusEffect:
			var damage := effect as DamageBonusEffect
			assert_eq(damage.affected_tags, AbilityTag.Tag.COMPANION)
			percent += damage.percent
	return percent


func _cluster_node_ids() -> PackedStringArray:
	var node_ids := PackedStringArray()
	for node in _tree.get_nodes():
		if node.cluster_id == &"gefolge" and node.kind != PassiveNode.Kind.KEYSTONE:
			node_ids.append(node.id)
	return node_ids


func _tags_of(ability_id: DungeonAbility.Id) -> int:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	return abilities.get_ability_tags()[ability_id]


func test_the_cluster_lies_between_seelenhunger_and_opfergabe_with_the_theme_attack() -> void:
	var cluster := _config.find_cluster(&"gefolge")

	assert_not_null(cluster)
	assert_eq(cluster.ring, 3)
	assert_eq(cluster.angle_deg, 180.0)
	assert_eq(cluster.zone, PassiveZone.Zone.RESILIENCE_DESTRUCTION)
	assert_eq(cluster.specialization_theme, &"angriff")
	assert_eq(cluster.notable_name, "Gefolge")
	assert_eq(cluster.small_node_count, 6)


func test_the_small_nodes_give_one_percent_and_the_notable_six_and_faster_attacks() -> void:
	var cluster := _config.find_cluster(&"gefolge")

	for variant in cluster.small_variants:
		assert_almost_eq(_companion_damage(variant), 1.0, 0.0001)
	assert_almost_eq(_companion_damage(cluster.notable), 6.0, 0.0001)
	var speed := 0.0
	for effect in cluster.notable.effects:
		if effect is CompanionBoostEffect:
			speed += (effect as CompanionBoostEffect).attack_speed_percent
	assert_almost_eq(speed, 10.0, 0.0001)


func test_the_cluster_color_differs_from_its_neighbours() -> void:
	var own := _config.find_cluster(&"gefolge").color
	for neighbor_id: StringName in [&"seele", &"opfer", &"blutrausch"]:
		var other := _config.find_cluster(neighbor_id).color
		var gap := absf(own.r - other.r) + absf(own.g - other.g) + absf(own.b - other.b)
		assert_gt(gap, 0.4, String(neighbor_id))


func test_the_herd_leader_hangs_behind_the_cluster_with_its_own_glyph() -> void:
	var node := _tree.find_node("keystone:herdenfuehrer")

	assert_not_null(node)
	assert_eq(node.cluster_id, &"gefolge")
	assert_eq(node.glyph, PassiveKeystoneDef.Glyph.HERD)
	assert_eq(node.display_name, "Herdenführer")
	assert_eq(node.rules.size(), 1)
	assert_true(node.rules[0] is CompanionLeaderRule)
	assert_true(node.description.contains("doppelten Schaden"))
	assert_true(node.description.contains("70 %"))


func test_the_effects_reach_the_ember_spirits_in_the_dungeon_and_the_arena() -> void:
	var effects := PassiveAllocation.active_effects_for_tags(
		_tree, _cluster_node_ids(), _tags_of(DungeonAbility.Id.EMBER_SPIRITS)
	)

	var tally := AbilityEffectTally.from_effects(effects)
	assert_almost_eq(tally.companion_shape.attack_speed_percent, 10.0, 0.0001)
	assert_almost_eq(tally.get_damage_factor(), 1.12, 0.0001, "6 kleine je 1 % und 6 % groß")
	var boost := BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	assert_almost_eq(boost.companion_shape.attack_speed_percent, 10.0, 0.0001)
	assert_almost_eq(boost.damage_factor, 1.12, 0.0001)


func test_the_effects_change_nothing_at_the_fireball() -> void:
	# Der Schaden passt nur zu Begleitern; der schnellere Angriff kommt beim Feuerball zwar in der
	# Summe an (wie bei Rastlose Geister des Seelenrufers), ändert dort aber nur die Form der
	# Begleiter, die er nicht hat.
	var effects := PassiveAllocation.active_effects_for_tags(
		_tree, _cluster_node_ids(), _tags_of(DungeonAbility.Id.FIREBALL)
	)

	for effect in effects:
		assert_true(effect is CompanionBoostEffect, effect.get_class())
	var tally := AbilityEffectTally.from_effects(effects)
	assert_almost_eq(tally.get_damage_factor(), 1.0, 0.0001)
	assert_almost_eq(tally.cooldown_multiplier, 1.0, 0.0001)
