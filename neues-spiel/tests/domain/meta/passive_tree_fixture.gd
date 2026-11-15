class_name PassiveTreeFixture
extends RefCounted
## Test-Hilfe für den Passivbaum: eine kleine, gültige Config mit zwei Gruppen (rechts "fire" mit
## 2 Pfadknoten, 3 Ringknoten auf Angriffsschaden +0,1 und Schlüsselknoten; unten "life" mit 1
## Pfadknoten, 2 Ringknoten auf Leben +5, ohne Schlüsselknoten). Level-ups bei 10, dann 20 EP je
## Level, 1 Punkt je Level, höchstens Level 5.


static func build_config() -> PassiveTreeConfig:
	var config := PassiveTreeConfig.new()
	config.xp_per_kill = 1.0
	config.xp_per_level = [10, 20] as Array[int]
	config.points_per_level = 1
	config.max_level = 5
	config.ring_radius = 50.0
	config.keystone_distance = 100.0
	config.cross_link_max_distance = 1000.0
	config.clusters = [build_fire(), build_life()] as Array[PassiveClusterDef]
	return config


static func build_fire() -> PassiveClusterDef:
	var cluster := PassiveClusterDef.new()
	cluster.id = &"fire"
	cluster.angle_deg = 0.0
	cluster.distance = 300.0
	cluster.path_node_count = 2
	cluster.ring_node_count = 3
	cluster.small_stat = Stats.StatKey.ATTACK_DAMAGE
	cluster.small_value = 0.1
	cluster.notable_name = "Glutherz"
	cluster.notable_stats = StatBlock.with_values({Stats.StatKey.CRIT_CHANCE: 0.02})
	cluster.keystone_name = "Doppelfeuer"
	cluster.keystone_description = "Ein Feuerball mehr."
	var extra := AdditionalProjectilesEffect.new()
	extra.count = 1
	extra.angle_offset_deg = 10.0
	cluster.keystone_effects = [extra] as Array[AbilityUpgradeEffect]
	return cluster


static func build_life() -> PassiveClusterDef:
	var cluster := PassiveClusterDef.new()
	cluster.id = &"life"
	cluster.angle_deg = 90.0
	cluster.distance = 300.0
	cluster.path_node_count = 1
	cluster.ring_node_count = 2
	cluster.small_stat = Stats.StatKey.MAX_HP
	cluster.small_value = 5.0
	cluster.notable_name = "Zähigkeit"
	cluster.notable_stats = StatBlock.with_values({Stats.StatKey.MAX_HP: 20.0})
	return cluster


static func build_tree() -> PassiveTree:
	return PassiveTree.build(build_config())
