class_name PassiveTreeFixture
extends RefCounted
## Test-Hilfe für den Passivbaum: eine kleine, gültige Config mit einem Ring (Radius 300) und zwei
## Clustern. Rechts "fire" (Zerstörung, 4 kleine Knoten auf Angriffsschaden +0,1, großer Knoten
## Glutherz) mit dem Schlüsselknoten "doppelfeuer" dahinter; unten "life" (Beständigkeit, 3 kleine
## Knoten auf Leben +5, großer Knoten Zähigkeit). Wegknoten geben in der Zerstörung +0,05
## Angriffsschaden, in der Beständigkeit +1 Leben; je zwei liegen zwischen Start und Cluster. Auf
## dem Weg zwischen beiden Clustern liegt die Fassung "s1". Level-ups bei 10, dann 20 EP je Level,
## 1 Punkt je Level, höchstens Level 5.


static func build_config() -> PassiveTreeConfig:
	var config := PassiveTreeConfig.new()
	config.xp_per_kill = 1.0
	config.xp_per_level = [10, 20] as Array[int]
	config.points_per_level = 1
	config.max_level = 5
	config.ring_radius = [300.0] as Array[float]
	config.cluster_radius = 50.0
	config.keystone_radius = 440.0
	config.path_spacing = 100.0
	config.radial_path_spacing = 100.0
	config.zones = (
		[
			build_zone(
				PassiveZone.Zone.DESTRUCTION, "Zerstörung", 0.0, Stats.StatKey.ATTACK_DAMAGE, 0.05
			),
			build_zone(
				PassiveZone.Zone.RESILIENCE, "Beständigkeit", 90.0, Stats.StatKey.MAX_HP, 1.0
			),
		]
		as Array[PassiveZoneDef]
	)
	config.clusters = [build_fire(), build_life()] as Array[PassiveClusterDef]
	config.keystones = [build_keystone()] as Array[PassiveKeystoneDef]
	var socket := PassiveSocketDef.new()
	socket.id = &"s1"
	socket.between_cluster_ids = [&"fire", &"life"] as Array[StringName]
	config.sockets = [socket] as Array[PassiveSocketDef]
	return config


static func build_zone(
	zone: PassiveZone.Zone, name: String, angle_deg: float, stat: Stats.StatKey, value: float
) -> PassiveZoneDef:
	var zone_def := PassiveZoneDef.new()
	zone_def.zone = zone
	zone_def.display_name = name
	zone_def.angle_deg = angle_deg
	zone_def.way_bonus = build_bonus({stat: value})
	return zone_def


static func build_bonus(values: Dictionary[Stats.StatKey, float]) -> PassiveNodeBonus:
	var bonus := PassiveNodeBonus.new()
	bonus.stats = StatBlock.with_values(values)
	return bonus


static func build_fire() -> PassiveClusterDef:
	var cluster := PassiveClusterDef.new()
	cluster.id = &"fire"
	cluster.zone = PassiveZone.Zone.DESTRUCTION
	cluster.ring = 1
	cluster.angle_deg = 0.0
	cluster.small_node_count = 4
	cluster.small_variants = (
		[build_bonus({Stats.StatKey.ATTACK_DAMAGE: 0.1})] as Array[PassiveNodeBonus]
	)
	cluster.notable_name = "Glutherz"
	cluster.notable = build_bonus({Stats.StatKey.CRIT_CHANCE: 0.02})
	return cluster


static func build_life() -> PassiveClusterDef:
	var cluster := PassiveClusterDef.new()
	cluster.id = &"life"
	cluster.zone = PassiveZone.Zone.RESILIENCE
	cluster.ring = 1
	cluster.angle_deg = 90.0
	cluster.small_node_count = 3
	cluster.small_variants = [build_bonus({Stats.StatKey.MAX_HP: 5.0})] as Array[PassiveNodeBonus]
	cluster.notable_name = "Zähigkeit"
	cluster.notable = build_bonus({Stats.StatKey.MAX_HP: 20.0})
	return cluster


static func build_keystone() -> PassiveKeystoneDef:
	var keystone := PassiveKeystoneDef.new()
	keystone.id = &"doppelfeuer"
	keystone.display_name = "Doppelfeuer"
	keystone.description = "Ein Geschoss mehr."
	keystone.glyph = PassiveKeystoneDef.Glyph.CHEVRONS
	keystone.attach_cluster_id = &"fire"
	var extra := AdditionalProjectilesEffect.new()
	extra.count = 1
	extra.angle_offset_deg = 10.0
	keystone.bonus = PassiveNodeBonus.new()
	keystone.bonus.description = "Ein Geschoss mehr."
	keystone.bonus.effects = [extra] as Array[AbilityUpgradeEffect]
	return keystone


static func build_tree() -> PassiveTree:
	return PassiveTree.build(build_config())
