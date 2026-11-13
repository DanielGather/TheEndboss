extends GutTest

# Neu (die Referenz hat keine Tests zu AbilityController.ts): die Feuerbälle der Figur im Dungeon
# (`advanceProjectiles`): fliegen, treffen in der Menge, schlagen ein, verlassen die Welt. Echte
# `FireballConfig` (Trefferradius 22,5, Rand 30) und Sprites; Feuerbälle mit 700 Einheiten pro
# Sekunde nach rechts.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const WORLD: Vector2 = Vector2(3000.0, 1688.0)

var _weapon: DungeonFireball


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _flight(origin: Vector2, damage: float = 10.0) -> FireballFlight:
	return FireballFlight.launch(origin, 0.0, 700.0, DamageRoll.create(damage, false))


func _volley(flights: Array[FireballFlight]) -> void:
	_weapon.launch_volley(flights)


func _enemies(xs: Array[float]) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in xs.size():
		enemies.append(TargetCandidate.create(str(index), Vector2(xs[index], 500.0), 24.0))
	return enemies


func test_every_flight_of_a_volley_gets_a_projectile() -> void:
	_volley([_flight(Vector2(100.0, 500.0)), _flight(Vector2(100.0, 520.0))])

	assert_eq(_weapon.get_projectiles().size(), 2)


func test_a_fireball_flies_and_its_projectile_follows() -> void:
	_volley([_flight(Vector2(100.0, 500.0))])

	assert_eq(_weapon.advance(100.0, _enemies([]), WORLD), [] as Array[AbilityHit])
	assert_almost_eq(_weapon.get_projectiles()[0].position.x, 170.0, 0.001)


func test_a_hit_is_returned_and_the_fireball_ends_with_an_impact() -> void:
	_volley([_flight(Vector2(100.0, 500.0), 7.0)])

	var hits := _weapon.advance(100.0, _enemies([200.0]), WORLD)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "0")
	assert_eq(hits[0].amount, 7.0)
	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_FIREBALL, "für den Talentbaum")
	assert_eq(_weapon.get_projectiles().size(), 0)
	assert_eq(_weapon.get_impacts().size(), 1)
	assert_almost_eq(_weapon.get_impacts()[0].position.x, 170.0, 0.001)


func test_a_piercing_fireball_flies_on_without_an_impact() -> void:
	var flight := _flight(Vector2(100.0, 500.0))
	flight.pierce_hits_remaining = 1
	_volley([flight])

	assert_eq(_weapon.advance(100.0, _enemies([200.0]), WORLD).size(), 1)
	assert_eq(_weapon.get_projectiles().size(), 1)
	assert_eq(_weapon.get_impacts().size(), 0)


func test_a_fireball_that_leaves_the_world_strikes_the_edge() -> void:
	_volley([_flight(Vector2(2990.0, 500.0))])

	_weapon.advance(100.0, _enemies([]), WORLD)

	assert_eq(_weapon.get_projectiles().size(), 0)
	assert_eq(_weapon.get_impacts().size(), 1)
	assert_eq(_weapon.get_impacts()[0].position, Vector2(3000.0, 500.0))


func test_a_fireball_just_inside_the_margin_flies_on() -> void:
	# 2990 + 70 = 3060 > 3000 + 30: weg; 2950 + 70 = 3020: noch da.
	_volley([_flight(Vector2(2950.0, 500.0))])

	_weapon.advance(100.0, _enemies([]), WORLD)

	assert_eq(_weapon.get_projectiles().size(), 1)


func test_the_debug_circles_follow_the_switch_also_for_new_fireballs() -> void:
	_volley([_flight(Vector2(100.0, 500.0))])
	_weapon.set_debug_visible(true)
	_volley([_flight(Vector2(100.0, 600.0))])

	for projectile in _weapon.get_projectiles():
		assert_true(projectile.is_debug_visible())
