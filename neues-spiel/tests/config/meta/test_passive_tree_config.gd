extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 7.3 bis 7.5, Etappe 6): die Inhalte des Passivbaums. Regel 8: Die
# `.tres` besteht `validate()`. Die Werte der Tabellen des PRDs stehen hier als Erwartung.

const CONFIG_PATH: String = "res://src/config/meta/passive_tree.tres"
const Z: int = PassiveZone.Zone.DESTRUCTION
const ZG: int = PassiveZone.Zone.DESTRUCTION_AGILITY
const G: int = PassiveZone.Zone.AGILITY
const GB: int = PassiveZone.Zone.AGILITY_RESILIENCE
const B: int = PassiveZone.Zone.RESILIENCE
const BZ: int = PassiveZone.Zone.RESILIENCE_DESTRUCTION

## [Ring, Sektor, großer Knoten] je Cluster (PRD 7.4).
const EXPECTED_CLUSTERS: Dictionary[StringName, Array] = {
	&"glut": [1, Z, "Glutkern"],
	&"krit": [1, ZG, "Scharfes Auge"],
	&"tempo": [1, G, "Leichtfuß"],
	&"erneuerung": [1, GB, "Erneuerung"],
	&"leben": [1, B, "Zähes Blut"],
	&"raub": [1, BZ, "Blutdurst"],
	&"wucht": [2, Z, "Wucht"],
	&"geschosse": [2, Z, "Zielwasser"],
	&"flaechenglut": [2, Z, "Flächenglut"],
	&"fokus": [2, G, "Fokus"],
	&"sammler": [2, G, "Sammler"],
	&"ausdauer": [2, GB, "Langer Atem"],
	&"panzer": [2, B, "Dickes Fell"],
	&"blutrausch": [2, BZ, "Blutrausch"],
	&"inferno": [3, Z, "Inferno"],
	&"henker": [3, Z, "Henkersblick"],
	&"meisterschuetze": [3, ZG, "Meisterschütze"],
	&"feuersbrunst": [3, Z, "Feuersbrunst"],
	&"sturm": [3, G, "Sturmruf"],
	&"windlauf": [3, G, "Windlauf"],
	&"quell": [3, GB, "Quell"],
	&"festung": [3, B, "Festung"],
	&"seele": [3, B, "Seelenhunger"],
	&"opfer": [3, BZ, "Opfergabe"],
	&"gefolge": [3, BZ, "Gefolge"],
}

## Schlüsselknoten -> Cluster (PRD 7.5).
const EXPECTED_KEYSTONES: Dictionary[StringName, StringName] = {
	&"glaskanone": &"inferno",
	&"blinkfeuer": &"henker",
	&"scharfschuetze": &"meisterschuetze",
	&"aschenmeer": &"feuersbrunst",
	&"schnellzauber": &"sturm",
	&"windglut": &"windlauf",
	&"trollblut": &"quell",
	&"bollwerk": &"festung",
	&"blutzoll": &"seele",
	&"seelenfeuer": &"opfer",
	&"herdenfuehrer": &"gefolge",
}

var _config: PassiveTreeConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as PassiveTreeConfig


func _keystone(keystone_id: StringName) -> PassiveKeystoneDef:
	for keystone in _config.keystones:
		if keystone.id == keystone_id:
			return keystone
	return null


func _damage_percent(bonus: PassiveNodeBonus, tags: int) -> float:
	for effect in bonus.effects:
		var damage := effect as DamageBonusEffect
		if damage != null and damage.affected_tags == tags:
			return damage.percent
	return 0.0


func test_the_config_is_valid() -> void:
	assert_eq(_config.validate(), [] as Array[String])


func test_the_layout_has_the_values_of_the_model() -> void:
	# Startwerte aus CFBTS (PRD 7.2). Die Wegabstände sind angepasst, damit der Baum rund 240
	# Knoten hat und ein Schlüsselknoten 18 bis 20 Punkte vom Start liegt (NOTES, Etappe 6).
	assert_eq(_config.ring_radius, [520.0, 900.0, 1290.0] as Array[float])
	assert_eq(_config.cluster_radius, 92.0)
	assert_eq(_config.keystone_radius, 1530.0)
	assert_eq(_config.start_name, "Ursprung")


func test_the_32_clusters_are_those_of_the_prd() -> void:
	# 24 aus PRD Stäbe/Runen/Passivbaum, 7 aus PRD Berufungen und Passivbaum 5.1 (Etappe 5), Gefolge
	# aus PRD Zauber, Auslöser, Runenwörter 4.9 (Etappe 7).
	assert_eq(_config.clusters.size(), 32)
	for cluster_id in EXPECTED_CLUSTERS:
		var cluster := _config.find_cluster(cluster_id)
		assert_not_null(cluster, cluster_id)
		if cluster == null:
			continue
		var expected: Array = EXPECTED_CLUSTERS[cluster_id]
		assert_eq([cluster.ring, cluster.zone, cluster.notable_name], expected, cluster_id)


func test_the_small_node_counts_follow_the_rings() -> void:
	# Ring 1 und 3: sechs kleine Knoten; Ring 2: abwechselnd fünf und sechs.
	for ring: int in [1, 3]:
		for cluster in _config.get_ring_clusters(ring):
			assert_eq(cluster.small_node_count, 6, String(cluster.id))
	var middle := _config.get_ring_clusters(2)
	for index in middle.size():
		assert_eq(
			middle[index].small_node_count, 5 if index % 2 == 0 else 6, String(middle[index].id)
		)


func test_every_cluster_lies_in_the_direction_of_its_sector() -> void:
	# Ein Cluster eines Hauptsektors liegt diesem am nächsten; einer einer Mischzone höchstens 45°
	# von deren Richtung.
	for cluster in _config.clusters:
		var zone_def := _config.find_zone(cluster.zone)
		if zone_def.way_bonus != null:
			assert_eq(
				_config.find_way_zone(cluster.angle_deg).zone, cluster.zone, String(cluster.id)
			)
		else:
			assert_lte(
				PassiveZone.angle_gap_deg(cluster.angle_deg, zone_def.angle_deg),
				45.0,
				String(cluster.id)
			)


func test_the_sectors_have_the_angles_and_way_bonuses_of_the_prd() -> void:
	var destruction := _config.find_zone(PassiveZone.Zone.DESTRUCTION)
	var resilience := _config.find_zone(PassiveZone.Zone.RESILIENCE)
	var agility := _config.find_zone(PassiveZone.Zone.AGILITY)

	assert_eq(_config.zones.size(), 6)
	assert_eq(
		[destruction.angle_deg, resilience.angle_deg, agility.angle_deg], [270.0, 150.0, 30.0]
	)
	assert_almost_eq(destruction.way_bonus.stats.attack_damage, 0.01, 0.0001)
	assert_almost_eq(resilience.way_bonus.stats.max_hp, 0.25, 0.0001)
	assert_almost_eq(agility.way_bonus.stats.move_speed, 0.33, 0.0001)
	for mixed: int in [ZG, GB, BZ]:
		assert_null(_config.find_zone(mixed).way_bonus, "Mischzonen haben keinen Leitwert")


func test_clusters_that_existed_before_keep_their_values() -> void:
	# PRD 7.4: „Die Stärke je Punkt bleibt damit gleich.“
	var glut := _config.find_cluster(&"glut")
	var panzer := _config.find_cluster(&"panzer")

	assert_almost_eq(glut.small_variants[0].stats.attack_damage, 0.02, 0.0001)
	assert_almost_eq(glut.notable.stats.attack_damage, 0.17, 0.0001)
	assert_almost_eq(glut.notable.stats.crit_damage, 0.008, 0.0001)
	assert_almost_eq(panzer.small_variants[0].stats.max_hp, 0.5, 0.0001)
	assert_almost_eq(panzer.notable.stats.max_hp, 5.0, 0.0001)
	assert_almost_eq(_config.find_cluster(&"inferno").notable.stats.attack_damage, 0.33, 0.0001)


func test_the_projectile_and_area_clusters_give_effects_with_a_tag_filter() -> void:
	var projectile := AbilityTag.Tag.PROJECTILE
	var area_or_aura := AbilityTag.Tag.AREA | AbilityTag.Tag.AURA
	var geschosse := _config.find_cluster(&"geschosse")
	var flaechenglut := _config.find_cluster(&"flaechenglut")

	# Startwerte des PRDs: +1 % und +4 % (Zielwasser), +6 % (Meisterschütze). In Etappe 9 gesenkt,
	# damit die stärkste Belegung mit 50 Punkten unter 12 % der Stärke bleibt (Regel 13).
	assert_eq(_damage_percent(geschosse.small_variants[0], projectile), 0.5)
	assert_true(geschosse.small_variants[1].effects[0] is ProjectileSpeedBonusEffect)
	assert_eq(_damage_percent(geschosse.notable, projectile), 3.0)
	assert_eq(_damage_percent(_config.find_cluster(&"meisterschuetze").notable, projectile), 4.0)
	assert_eq(_damage_percent(flaechenglut.small_variants[0], area_or_aura), 1.0)
	assert_true(flaechenglut.small_variants[1].effects[0] is AreaBonusEffect)
	assert_eq(_damage_percent(_config.find_cluster(&"feuersbrunst").notable, area_or_aura), 6.0)
	var sammler := _config.find_cluster(&"sammler")
	# PRD Karten, Builds und Entwicklungen 6.4: Lauftempo statt Aufsammelradius.
	assert_eq(sammler.small_variants[0].percent_stats.move_speed, 0.01)
	assert_eq(sammler.notable.percent_stats.move_speed, 0.05)
	assert_eq(sammler.notable.effects.size(), 0)


func test_the_keystones_hang_on_the_outer_ring() -> void:
	# Seit PRD Berufungen und Passivbaum Etappe 6: 17 (die sieben neuen prüft
	# test_passive_keystones_new.gd); seit PRD Zauber, Auslöser, Runenwörter Etappe 7: 18
	# (Herdenführer, test_companion_leader_rule.gd).
	assert_eq(_config.keystones.size(), 18)
	for keystone_id in EXPECTED_KEYSTONES:
		var keystone := _keystone(keystone_id)
		assert_not_null(keystone, keystone_id)
		if keystone == null:
			continue
		assert_eq(keystone.attach_cluster_id, EXPECTED_KEYSTONES[keystone_id], keystone_id)
		assert_eq(_config.find_cluster(keystone.attach_cluster_id).ring, 3, keystone_id)


func test_the_keystones_have_the_effects_of_the_prd() -> void:
	var projectile := AbilityTag.Tag.PROJECTILE
	var area_or_aura := AbilityTag.Tag.AREA | AbilityTag.Tag.AURA
	var glass := _keystone(&"glaskanone").bonus
	assert_eq([glass.stats.crit_chance, glass.stats.crit_damage], [0.1, 0.4])
	assert_eq(glass.percent_stats.max_hp, -0.4)
	var sniper := _keystone(&"scharfschuetze").bonus
	# Startwert des PRDs: 25 %; in Etappe 9 auf 16 % gesenkt (Regel 13, wie oben).
	assert_eq(_damage_percent(sniper, projectile), 16.0)
	assert_eq(_damage_percent(sniper, area_or_aura), -16.0)
	var ashes := _keystone(&"aschenmeer").bonus
	assert_eq(_damage_percent(ashes, area_or_aura), 25.0)
	assert_eq(_damage_percent(ashes, projectile), -20.0)
	var troll := _keystone(&"trollblut").bonus.percent_stats
	assert_eq(troll.hp_regen, 1.0, "doppelte Regeneration")
	assert_almost_eq(troll.lifesteal, -1.0, 0.002, "kein Lebensraub (knapp über -1)")
	var bulwark := _keystone(&"bollwerk").bonus.percent_stats
	assert_eq([bulwark.max_hp, bulwark.attack_damage], [0.25, -0.15])
	var toll := _keystone(&"blutzoll").bonus.percent_stats
	assert_eq(toll.lifesteal, 0.5)
	assert_almost_eq(toll.hp_regen, -1.0, 0.002)
	assert_eq(_damage_percent(_keystone(&"seelenfeuer").bonus, 0), 15.0)
	assert_eq(_keystone(&"seelenfeuer").bonus.percent_stats.max_hp, -0.13)


func test_no_keystone_names_the_starting_spell() -> void:
	for keystone in _config.keystones:
		assert_false(keystone.description.contains("Feuerb"), String(keystone.id))
	for former: StringName in [&"durchbohrende_glut", &"glutbersten"]:
		assert_null(_keystone(former), "ist jetzt eine Rune")


func test_the_five_sockets_are_those_of_the_prds() -> void:
	var pairs: Array = []
	for socket in _config.sockets:
		pairs.append([socket.between_cluster_ids[0], socket.between_cluster_ids[1]])

	assert_eq(
		pairs,
		[
			[&"wucht", &"geschosse"],
			[&"fokus", &"sammler"],
			[&"ausdauer", &"panzer"],
			[&"panzer", &"blutrausch"],
			[&"festung", &"schutzwall"],
		]
	)


func test_a_broken_config_names_its_problems() -> void:
	var config := PassiveTreeFixture.build_config()
	config.keystones[0].attach_cluster_id = &"nope"
	config.sockets[0].between_cluster_ids = [&"fire", &"fire"] as Array[StringName]
	config.clusters[1].ring = 2
	config.clusters[0].small_variants.clear()

	var problems := config.validate()

	assert_true(problems.has('keystones[doppelfeuer]: den Cluster "nope" gibt es nicht.'))
	assert_true(
		problems.has("sockets[s1]: between_cluster_ids braucht genau zwei verschiedene Cluster.")
	)
	assert_true(problems.has("clusters[life]: den Ring 2 gibt es nicht."))
	assert_true(problems.has("clusters[fire]: small_variants braucht mindestens einen Eintrag."))


func test_a_bonus_that_gives_nothing_or_drops_a_value_to_zero_is_refused() -> void:
	var empty := PassiveNodeBonus.new()
	var too_low := PassiveTreeFixture.build_bonus({})
	too_low.percent_stats = StatBlock.with_values({Stats.StatKey.MAX_HP: -1.0})

	assert_eq(empty.validate(), ["gibt nichts (weder Werte noch Effekte)."] as Array[String])
	assert_eq(too_low.validate(), ["percent_stats: MAX_HP muss über -1 liegen."] as Array[String])
