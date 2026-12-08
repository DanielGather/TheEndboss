extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 7.4, Etappe 6): Die Effekte der vergebenen Knoten des Passivbaums
# erreichen jede Fähigkeit, nicht nur die des Stabs. Jede Fähigkeit nimmt nur, was zu ihren Tags
# passt. Echter Baum: der große Knoten „Flächenglut“ gibt +4 % Schaden und +4 % Radius mit Flächen
# und Auren, „Sammler“ +10 % Aufsammelradius, „Zielwasser“ +4 % Schaden mit Geschossen.

var _content: GameContent
var _tree: PassiveTree
var _abilities: DungeonAbilitiesConfig
var _character: AbilityCharacterStats


func before_all() -> void:
	_content = SaveFixture.load_content()
	_tree = PassiveTree.build(_content.passive_tree)
	_abilities = _content.dungeon.abilities
	_character = AbilityCharacterStats.from_final_stats(
		CharacterStats.compute_final_stats([], _content), _content.character_config
	)


## Der Schadens-Zuschlag eines Knotens (in Prozent) für Fähigkeiten mit diesen Tags, aus der
## Config gelesen (Etappe 9 hat die Werte eingestellt).
func _damage_percent_of(node_id: String, tags: int) -> float:
	for effect in _tree.find_node(node_id).effects:
		var damage := effect as DamageBonusEffect
		if damage != null and damage.affected_tags == tags:
			return damage.percent
	return 0.0


func _effects_of(node_id: String, ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]:
	return PassiveAllocation.active_effects_for_tags(
		_tree, PackedStringArray([node_id]), _abilities.get_ability_tags()[ability_id]
	)


func test_an_effect_only_reaches_abilities_with_a_matching_tag() -> void:
	var area_node := "flaechenglut:notable"
	var projectile_node := "geschosse:notable"

	assert_eq(_effects_of(area_node, DungeonAbility.Id.FIREBALL).size(), 0, "Geschoss")
	assert_eq(_effects_of(area_node, DungeonAbility.Id.FIREWAVE).size(), 2, "Schaden und Radius")
	assert_eq(_effects_of(area_node, DungeonAbility.Id.FLAME_CLOAK).size(), 2)
	assert_eq(_effects_of(area_node, DungeonAbility.Id.METEOR_SHOWER).size(), 2)
	# Zielwasser: Schaden mit Geschossen (nur Geschosse) und Geschosstempo (ohne Tag-Filter).
	assert_eq(_effects_of(projectile_node, DungeonAbility.Id.FIREBALL).size(), 2)
	assert_eq(_effects_of(projectile_node, DungeonAbility.Id.FIREWAVE).size(), 1)


func test_an_area_node_changes_the_fire_wave() -> void:
	var plain := FirewaveStats.compute(_abilities.firewave, _character)

	var boosted := FirewaveStats.compute(
		_abilities.firewave,
		_character,
		_effects_of("flaechenglut:notable", DungeonAbility.Id.FIREWAVE)
	)

	assert_almost_eq(boosted.damage_per_pulse, plain.damage_per_pulse * 1.04, 0.0001)
	assert_almost_eq(boosted.radius_px, plain.radius_px * 1.04, 0.0001)


func test_an_area_node_changes_the_flame_cloak() -> void:
	var none: Array[AbilityUpgradeEffect] = []
	var plain := FlameCloakStats.compute(_abilities.flame_cloak, _character, none)

	var boosted := FlameCloakStats.compute(
		_abilities.flame_cloak,
		_character,
		_effects_of("flaechenglut:notable", DungeonAbility.Id.FLAME_CLOAK)
	)

	assert_almost_eq(boosted.damage_per_tick, plain.damage_per_tick * 1.04, 0.0001)
	assert_almost_eq(boosted.radius_px, plain.radius_px * 1.04, 0.0001)


func test_an_area_node_changes_the_meteor_shower() -> void:
	var none: Array[AbilityUpgradeEffect] = []
	var plain := MeteorShowerStats.compute(_abilities.meteor_shower, _character, none)

	var boosted := MeteorShowerStats.compute(
		_abilities.meteor_shower,
		_character,
		_effects_of("flaechenglut:notable", DungeonAbility.Id.METEOR_SHOWER)
	)

	assert_almost_eq(boosted.damage_per_strike, plain.damage_per_strike * 1.04, 0.0001)
	assert_almost_eq(boosted.radius_px, plain.radius_px * 1.04, 0.0001)


func test_an_area_node_does_not_change_the_projectile_of_the_staff() -> void:
	var none: Array[AbilityUpgradeEffect] = []
	var plain := AbilityStats.compute(_abilities.fireball, _character, none)

	var with_area_node := AbilityStats.compute(
		_abilities.fireball,
		_character,
		none,
		null,
		_effects_of("flaechenglut:notable", DungeonAbility.Id.FIREBALL)
	)
	var with_projectile_node := AbilityStats.compute(
		_abilities.fireball,
		_character,
		none,
		null,
		_effects_of("geschosse:notable", DungeonAbility.Id.FIREBALL)
	)

	var projectile_bonus := _damage_percent_of("geschosse:notable", AbilityTag.Tag.PROJECTILE)
	assert_gt(projectile_bonus, 0.0)
	assert_almost_eq(with_area_node.damage_per_hit, plain.damage_per_hit, 0.0001)
	assert_almost_eq(
		with_projectile_node.damage_per_hit,
		plain.damage_per_hit * (1.0 + projectile_bonus / 100.0),
		0.0001
	)
	assert_almost_eq(
		with_projectile_node.projectile_speed_px, plain.projectile_speed_px * 1.05, 0.0001
	)


func test_a_collector_node_gives_move_speed_instead_of_pickup_radius() -> void:
	var allocated := PackedStringArray(["sammler:notable", "sammler:small:0", "sammler:small:1"])

	# PRD Karten, Builds und Entwicklungen 6.4: großer Knoten +5 %, kleiner Knoten 0 +1 % Lauftempo.
	var percent := PassiveAllocation.compute_percent_bonus(_tree, allocated)
	assert_almost_eq(percent.move_speed, 0.06, 0.0001)
	assert_eq(PassiveAllocation.get_pickup_radius_percent(_tree, allocated), 0.0)


func test_the_keystone_sniper_weakens_areas_and_strengthens_projectiles() -> void:
	var none: Array[AbilityUpgradeEffect] = []
	var plain_wave := FirewaveStats.compute(_abilities.firewave, _character)
	var plain_shot := AbilityStats.compute(_abilities.fireball, _character, none)

	var wave := FirewaveStats.compute(
		_abilities.firewave,
		_character,
		_effects_of("keystone:scharfschuetze", DungeonAbility.Id.FIREWAVE)
	)
	var shot := AbilityStats.compute(
		_abilities.fireball,
		_character,
		none,
		null,
		_effects_of("keystone:scharfschuetze", DungeonAbility.Id.FIREBALL)
	)

	var area_tags := AbilityTag.Tag.AREA | AbilityTag.Tag.AURA
	var bonus := _damage_percent_of("keystone:scharfschuetze", AbilityTag.Tag.PROJECTILE)
	var penalty := _damage_percent_of("keystone:scharfschuetze", area_tags)
	assert_gt(bonus, 0.0)
	assert_lt(penalty, 0.0)
	assert_almost_eq(
		wave.damage_per_pulse, plain_wave.damage_per_pulse * (1.0 + penalty / 100.0), 0.0001
	)
	assert_almost_eq(shot.damage_per_hit, plain_shot.damage_per_hit * (1.0 + bonus / 100.0), 0.0001)


func test_the_player_power_counts_only_what_fits_the_ability_of_the_staff() -> void:
	# Die Stärke misst die Fertigkeit des Stabs (ein Geschoss): Ein Flächen-Knoten zählt dort nur
	# mit seinem Schätzfaktor, nicht als Schaden des Geschosses.
	var stats := CharacterStats.compute_final_stats([], _content)
	var area_node := _tree.find_node("flaechenglut:notable")
	var projectile_node := _tree.find_node("geschosse:notable")

	var plain := _power(stats, [] as Array[PassiveNode])
	var with_area := _power(stats, [area_node] as Array[PassiveNode])
	var with_projectile := _power(stats, [projectile_node] as Array[PassiveNode])

	var projectile_bonus := _damage_percent_of("geschosse:notable", AbilityTag.Tag.PROJECTILE)
	assert_almost_eq(with_area.dps, plain.dps * area_node.power_dps_factor, 0.0001)
	assert_almost_eq(with_projectile.dps, plain.dps * (1.0 + projectile_bonus / 100.0), 0.0001)


func _power(stats: FinalStats, nodes: Array[PassiveNode]) -> PlayerPowerResult:
	return PlayerPower.compute(
		stats,
		stats,
		_abilities.fireball,
		_content.character_config,
		_content.dungeon.power,
		[] as Array[MasteryNodeDef],
		nodes
	)
