extends GutTest

# Neu (die Referenz hat keine Tests zu MeteorShowerController.ts): Spawn-Takt, Obergrenze,
# Platzierung (`MeteorSpawnPosition`), Zustände (`HazardZone`: Warnung → Einschlag → weg) und die
# Treffer: Jeder Meteor trifft beim Einschlag genau einmal alle Gegner in seinem Radius mit einem
# eigenen Wurf. Echte `MeteorShowerConfig` (Warnung 1500 ms, Einschlag 200 ms, Radius 120, 2 je
# Spawn, höchstens 12, Spawn-Radius 1000, Überlappung 0,25, Intervall 2500 ms); Charakter mit
# Angriff 10, Basiswert 10, ohne Krit: Schaden 1,5 mal 10 = 15.

const CONFIG_PATH: String = "res://src/config/dungeon/meteor_shower_config.tres"
const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const PLAYER: Vector2 = Vector2(1500.0, 844.0)

var _config: MeteorShowerConfig


func before_each() -> void:
	_config = (load(CONFIG_PATH) as MeteorShowerConfig).duplicate()


func _stats(effects: Array[AbilityUpgradeEffect] = []) -> MeteorShowerStats:
	var character := AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0)
	return MeteorShowerStats.compute(_config, character, effects)


func _advance(
	ability: MeteorShowerAbility,
	delta_ms: float,
	enemies: Array[TargetCandidate] = [],
	rng: RandomNumberGenerator = null,
	stats: MeteorShowerStats = null
) -> Array[AbilityHit]:
	var used_stats := _stats() if stats == null else stats
	var used_rng := rng
	if used_rng == null:
		# Fester Seed: Die Platzierung soll in jedem Lauf gleich sein.
		used_rng = RandomNumberGenerator.new()
		used_rng.seed = 1
	return ability.advance(delta_ms, used_stats, _config, PLAYER, WORLD, enemies, used_rng)


func _enemy_at(enemy_id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, position, 24.0)


func test_the_first_meteors_fall_at_once_as_warnings_at_valid_places() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var twin := RandomNumberGenerator.new()
	twin.seed = 12
	var no_meteors: Array[CircleHitbox] = []
	var first_place := MeteorSpawnPosition.find_valid(
		PLAYER, 1000.0, 120.0, WORLD, no_meteors, 0.25, twin
	)
	var ability := MeteorShowerAbility.new()

	_advance(ability, 16.0, [], rng)

	var zones := ability.get_zones()
	assert_eq(zones.size(), 2)
	assert_eq(zones[0].position, first_place)
	assert_eq(zones[0].radius, 120.0)
	for zone in zones:
		assert_eq(zone.state, HazardZone.State.WARNING)
		assert_almost_eq(zone.remaining_ms, 1500.0 - 16.0, 0.001, "tickt im selben Schritt")


func test_meteors_of_one_spawn_do_not_overlap_more_than_allowed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ability := MeteorShowerAbility.new()
	_advance(ability, 16.0, [], rng)

	var zones := ability.get_zones()
	assert_gte(zones[0].position.distance_to(zones[1].position), (120.0 + 120.0) * 0.75)


func test_after_the_warning_each_meteor_hits_every_enemy_in_its_radius_once() -> void:
	# Radius 120 plus Gegnerradius 24 = 144: 143,9 vom Mittelpunkt trifft, 144,1 nicht (in einer
	# schrägen Richtung ist genau 144 in 32 Bit mal knapp drüber, mal drunter); geprüft weg vom
	# zweiten Meteor.
	var ability := MeteorShowerAbility.new()
	_advance(ability, 16.0)
	var zones := ability.get_zones()
	var away := (zones[0].position - zones[1].position).normalized()
	var enemies: Array[TargetCandidate] = [
		_enemy_at("in", zones[0].position + away * 143.9),
		_enemy_at("out", zones[0].position + away * 144.1),
	]

	assert_eq(_advance(ability, 1483.0, enemies).size(), 0, "noch Warnung")
	var hits := _advance(ability, 1.0, enemies)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "in")
	assert_eq(hits[0].amount, 15.0)
	assert_false(hits[0].is_crit)
	assert_eq(_advance(ability, 16.0, enemies).size(), 0, "nur einmal je Meteor")


func test_a_meteor_vanishes_after_its_active_time() -> void:
	var ability := MeteorShowerAbility.new()
	_advance(ability, 16.0)
	_advance(ability, 1484.0)
	assert_eq(ability.get_zones()[0].state, HazardZone.State.ACTIVE)

	_advance(ability, 199.0)
	assert_eq(ability.get_zones().size(), 2)
	_advance(ability, 1.0)

	assert_eq(ability.get_zones().size(), 0)


func test_the_next_spawn_comes_after_the_spawn_interval() -> void:
	var ability := MeteorShowerAbility.new()
	_advance(ability, 16.0)
	_advance(ability, 1484.0)
	_advance(ability, 200.0)
	assert_eq(ability.get_zones().size(), 0, "nach 1700 ms vorbei")
	# Der Takt begann nach dem ersten Schritt (16 ms): fällig bei 16 + 2500.
	_advance(ability, 815.0)
	assert_eq(ability.get_zones().size(), 0)
	_advance(ability, 1.0)

	assert_eq(ability.get_zones().size(), 2)


func test_no_new_spawn_while_the_maximum_is_reached() -> void:
	# Obergrenze 4: Genau 4 vorhandene Meteore lassen keinen neuen Schwung zu.
	_config.max_concurrent_strikes = 4
	var ability := MeteorShowerAbility.new()
	var extra := MeteorShowerExtraStrikesEffect.new()
	extra.count = 2
	var stats := _stats([extra] as Array[AbilityUpgradeEffect])
	var rng := RandomNumberGenerator.new()
	_advance(ability, 16.0, [], rng, stats)
	assert_eq(ability.get_zones().size(), 4, "2 + 2")
	# Nach 2500 ms wäre der nächste Schwung fällig; die vier Einschläge sind noch da.
	_advance(ability, 2499.0, [], rng, stats)
	_advance(ability, 1.0, [], rng, stats)
	assert_eq(ability.get_zones().size(), 4, "kein neuer Schwung über der Obergrenze")

	_advance(ability, 199.0, [], rng, stats)
	assert_eq(ability.get_zones().size(), 0)
	_advance(ability, 1.0, [], rng, stats)

	assert_eq(ability.get_zones().size(), 4, "der aufgeschobene Schwung")


func test_each_meteor_rolls_its_own_damage() -> void:
	# Krit-Chance 0,5: zwei Meteore, zwei Würfe beim Einschlag (nach den Würfen der Platzierung).
	var character := AbilityCharacterStats.create(10.0, 0.5, 2.0, 0.0, 0.0, 10.0)
	var no_effects: Array[AbilityUpgradeEffect] = []
	var stats := MeteorShowerStats.compute(_config, character, no_effects)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var ability := MeteorShowerAbility.new()
	_advance(ability, 16.0, [], rng, stats)
	var zones := ability.get_zones()
	var enemies: Array[TargetCandidate] = [
		_enemy_at("a", zones[0].position), _enemy_at("b", zones[1].position)
	]
	var twin := RandomNumberGenerator.new()
	twin.state = rng.state
	var first := 30.0 if twin.randf() < 0.5 else 15.0
	var second := 30.0 if twin.randf() < 0.5 else 15.0

	var hits := _advance(ability, 1484.0, enemies, rng, stats)

	var by_target: Dictionary[String, float] = {}
	for hit in hits:
		by_target[hit.target_id] = hit.amount
	assert_eq(rng.state, twin.state, "ein Wurf je Meteor")
	assert_true(by_target.has("a"))
	assert_true(by_target.has("b"))
	assert_eq(hits[0].amount, first)
	assert_eq(hits[hits.size() - 1].amount, second)


func test_a_spawn_is_never_cut_by_the_maximum() -> void:
	_config.max_concurrent_strikes = 3
	var extra := MeteorShowerExtraStrikesEffect.new()
	extra.count = 2
	var ability := MeteorShowerAbility.new()

	_advance(ability, 16.0, [], null, _stats([extra] as Array[AbilityUpgradeEffect]))

	assert_eq(ability.get_zones().size(), 4, "2 + 2, nicht auf 3 gekappt")


## Kleinster Abstand zwischen zwei Meteoren dieser Liste.
func _closest_distance(zones: Array[HazardZone]) -> float:
	var closest := INF
	for first in zones.size():
		for second in range(first + 1, zones.size()):
			closest = minf(closest, zones[first].position.distance_to(zones[second].position))
	return closest


func test_meteors_of_a_tight_spawn_keep_the_allowed_overlap() -> void:
	# Spawn-Radius 150 (eng), 2 je Spawn: Abstand mindestens (120 + 120) mal (1 - 0,25) = 180.
	_config.spawn_radius_around_player_px = 150.0
	var ability := MeteorShowerAbility.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2

	_advance(ability, 16.0, [], rng)

	assert_gte(_closest_distance(ability.get_zones()), 180.0)


func test_the_allowed_overlap_comes_from_the_config() -> void:
	# Überlappung 0: Abstand mindestens 240.
	_config.spawn_radius_around_player_px = 300.0
	_config.max_overlap_fraction = 0.0
	var ability := MeteorShowerAbility.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2

	_advance(ability, 16.0, [], rng)

	assert_gte(_closest_distance(ability.get_zones()), 240.0)


func test_a_new_spawn_keeps_its_distance_to_meteors_still_there() -> void:
	# Warnung 3000 ms: Beim zweiten Schwung (2516 ms) liegt der erste noch. Je ein Meteor.
	_config.spawn_radius_around_player_px = 150.0
	_config.strikes_per_spawn = 1
	_config.warning_duration_ms = 3000.0
	var ability := MeteorShowerAbility.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	_advance(ability, 16.0, [], rng)
	_advance(ability, 2500.0, [], rng)

	var zones := ability.get_zones()

	assert_eq(zones.size(), 2)
	assert_gte(_closest_distance(zones), 180.0)


# Wandlung Weltenbrecher (PRD Fähigkeiten-Wandlung 4.1)


func test_the_worldbreaker_drops_one_meteor_on_the_densest_group_and_pushes_the_hit() -> void:
	var stats := _stats([MeteorWorldbreakerEffect.new()] as Array[AbilityUpgradeEffect])
	var group: Array[TargetCandidate] = [
		_enemy_at("lonely", PLAYER + Vector2(-600, 0)),
		_enemy_at("pack_a", PLAYER + Vector2(400, 300)),
		_enemy_at("pack_b", PLAYER + Vector2(450, 320)),
	]
	var ability := MeteorShowerAbility.new()

	_advance(ability, 16.0, group, null, stats)

	var zones := ability.get_zones()
	assert_eq(zones.size(), 1)
	assert_eq(zones[0].radius, stats.radius_px)
	assert_true([PLAYER + Vector2(400, 300), PLAYER + Vector2(450, 320)].has(zones[0].position))
	assert_almost_eq(zones[0].remaining_ms, _config.warning_duration_ms * 1.5 - 16.0, 0.001)

	var hits := _advance(ability, stats.warning_duration_ms, group, null, stats)

	assert_eq(hits.size(), 2, "der Einzelgänger steht außerhalb")
	for hit in hits:
		assert_almost_eq(hit.push.length(), 140.0, 0.001)


# Wandlungen Sternenregen und Glutkrater (PRD Fähigkeiten-Wandlung 4.1)


func test_the_starfall_covers_the_area_with_a_grid_that_lands_as_a_wave() -> void:
	var stats := _stats([MeteorStarfallEffect.new()] as Array[AbilityUpgradeEffect])
	var ability := MeteorShowerAbility.new()

	_advance(ability, 16.0, [], null, stats)

	var zones := ability.get_zones()
	var area := StarfallGrid.build_area(PLAYER, stats.starfall.cover_size_px, WORLD)
	var expected := StarfallGrid.build_points(
		area,
		stats.radius_px * stats.starfall.grid_spacing_factor,
		stats.starfall.max_strikes_per_shower
	)
	assert_eq(zones.size(), expected.size())
	var shortest := INF
	var longest := 0.0
	for zone in zones:
		shortest = minf(shortest, zone.remaining_ms)
		longest = maxf(longest, zone.remaining_ms)
	assert_between(
		shortest,
		stats.warning_duration_ms - 16.0,
		stats.warning_duration_ms - 16.0 + stats.starfall.sweep_duration_ms * 0.5
	)
	assert_gt(longest - shortest, stats.starfall.sweep_duration_ms * 0.5, "eine Welle")


func test_the_ember_crater_leaves_lava_that_burns_enemies_in_ticks() -> void:
	var crater := MeteorEmberCraterEffect.new()
	crater.lava = FirePuddleParams.new()
	crater.lava.tick_ms = 500.0
	crater.lava.duration_ms = 3000.0
	crater.lava.damage_percent = 20.0
	var stats := _stats([crater] as Array[AbilityUpgradeEffect])
	var ability := MeteorShowerAbility.new()
	_advance(ability, 16.0, [], null, stats)
	var zone := ability.get_zones()[0]
	var enemy := _enemy_at("burning", zone.position)
	_advance(ability, stats.warning_duration_ms, [enemy], null, stats)

	assert_eq(ability.get_lava().size(), stats.strikes_per_spawn)
	assert_almost_eq(ability.get_lava()[0].radius_px, stats.radius_px * crater.radius_factor, 0.001)
	var burns := _advance(ability, 500.0, [enemy], null, stats)

	assert_gt(burns.size(), 0)
	for burn in burns:
		assert_true(burn.is_burn)
		assert_almost_eq(burn.amount, stats.lava_hit_damage * 0.2, 0.001)
