extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Rang 4): die Feuerbälle der Figur mit Sonnenfeuer, Splitterglut
# und Glutsamen. Echte `FireballConfig` (Trefferradius 22,5); Feuerbälle mit 700 Einheiten pro
# Sekunde nach rechts, 10 Schaden.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const PLAYER: Vector2 = Vector2(100.0, 500.0)

var _weapon: DungeonFireball


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _launch(talent_effect: AbilityUpgradeEffect) -> FireballFlight:
	var flight := FireballFlight.launch(PLAYER, 0.0, 700.0, DamageRoll.create(10.0, false))
	flight.talents = (
		AbilityEffectTally
		. from_effects([talent_effect] as Array[AbilityUpgradeEffect])
		. fireball_talents
	)
	flight.hit_radius_scale = flight.talents.size_multiplier
	_weapon.launch_volley([flight] as Array[FireballFlight])
	return flight


func _enemy(id: String, position: Vector2) -> Array[TargetCandidate]:
	return [TargetCandidate.create(id, position, 24.0)] as Array[TargetCandidate]


func test_a_sunfire_fireball_hits_an_enemy_its_normal_circle_would_miss() -> void:
	_launch(SunfireEffect.new())

	# 22,5 + 24 = 46,5 normal; mal 2,5 sind es 56,25 + 24.
	var hits := _weapon.advance(100.0, _enemy("1", Vector2(170.0, 570.0)), WORLD, PLAYER)

	assert_eq(hits.size(), 1)
	assert_eq(_weapon.get_projectiles().size(), 1, "fliegt weiter")


func test_a_shattering_fireball_ends_at_its_first_hit_and_sends_out_its_shards() -> void:
	_launch(ShatterEffect.new())

	var hits := _weapon.advance(100.0, _enemy("1", Vector2(200.0, 500.0)), WORLD, PLAYER)

	assert_eq(hits.size(), 1)
	assert_eq(_weapon.get_impacts().size(), 1)
	assert_eq(_weapon.get_projectiles().size(), 5, "die Splitter fliegen")
	assert_eq(_weapon.get_projectiles()[0].flight.shard_generation, 1)


func test_a_shard_goes_out_at_its_range_without_an_impact() -> void:
	_launch(ShatterEffect.new())
	_weapon.advance(100.0, _enemy("1", Vector2(200.0, 500.0)), WORLD, PLAYER)

	for _frame in 5:
		_weapon.advance(100.0, [] as Array[TargetCandidate], WORLD, PLAYER)

	assert_eq(_weapon.get_projectiles().size(), 0, "220 Einheiten bei 600 pro Sekunde")
	assert_eq(_weapon.get_impacts().size(), 1, "nur der des Feuerballs")


func test_a_hit_with_ember_seed_leaves_a_puddle_whose_ticks_count_for_the_fireball() -> void:
	var ember_seed := EmberSeedEffect.new()
	ember_seed.puddle = FirePuddleParams.new()
	_launch(ember_seed)
	var enemies := _enemy("1", Vector2(200.0, 500.0))
	_weapon.advance(100.0, enemies, WORLD, PLAYER)
	assert_eq(_weapon.get_puddles().size(), 1)

	var hits := _weapon.advance(500.0, enemies, WORLD, PLAYER)

	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].amount, 2.0, 0.0001, "20 % von 10")
	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_FIREBALL)


func test_the_lifesteal_of_the_fireball_scales_the_own_coefficients_of_its_hits() -> void:
	var shard_hit := AbilityHit.create("1", 10.0)
	shard_hit.lifesteal_coefficient = 0.5
	var plain_hit := AbilityHit.create("2", 10.0)

	var hits := AbilityHit.scale_lifesteal_all([shard_hit, plain_hit] as Array[AbilityHit], 0.8)

	assert_almost_eq(hits[0].lifesteal_coefficient, 0.4, 0.0001)
	assert_almost_eq(hits[1].lifesteal_coefficient, 0.8, 0.0001)


func test_with_korona_the_fireball_leaves_a_trail_of_puddles_along_its_path() -> void:
	var korona := KoronaEffect.new()
	korona.trail = FirePuddleParams.new()
	korona.trail.radius_px = 30.0
	korona.drop_interval_px = 60.0
	_launch(korona)

	_weapon.advance(100.0, [] as Array[TargetCandidate], WORLD, PLAYER)

	var puddles := _weapon.get_puddles()
	assert_eq(puddles.size(), 2, "70 geflogen: die Pfützen bei 0 und 60 sind fällig")
	assert_eq(puddles[0].radius_px, 30.0)
