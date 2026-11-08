extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 7): Im Dungeon feuert jeder 3. Schuss mit
# Zwillingsfeuer einen zweiten Feuerball (8 Grad versetzt, 80 ms später, eigener Wurf), und jeder
# 10. Schuss mit Glutkern ist ein größerer Feuerball, der beim Einschlag alle Gegner im Radius 90
# trifft (ohne den direkt getroffenen doppelt). Ohne die Effekte schießt `launch_shot` wie bisher.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const WORLD: Vector2 = Vector2(3000.0, 1688.0)

var _weapon: DungeonFireball
var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _use_effects(effect_ids: Array[String]) -> void:
	var grid: Array[GridItemEntry] = []
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		grid.append(GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0))
		assigned[instance_id] = effect_ids[index]
	_weapon.effects = FireballEffects.create(ArtworkEffectSet.from_grid(grid, assigned, _pool))


func _stats() -> EffectiveAbilityStats:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	return EffectiveAbilityStats.create(
		10.0, 500.0, 750.0, 350.0, 0.0, 2.0, 0.0, plans, 0, 0.0, 0.6
	)


func _shoot(count: int) -> void:
	for shot in count:
		_weapon.launch_shot(_stats(), 0.0, Vector2(100.0, 500.0), RandomNumberGenerator.new())


func test_without_effects_each_shot_is_one_normal_fireball() -> void:
	_use_effects([] as Array[String])

	_shoot(10)

	assert_eq(_weapon.get_projectiles().size(), 10)
	for projectile in _weapon.get_projectiles():
		assert_false(projectile.flight.is_twin)
		assert_false(projectile.flight.is_ember_core)


func test_every_third_shot_with_twin_fire_has_a_second_fireball_after_the_delay() -> void:
	_use_effects(["twin_fire"] as Array[String])

	_shoot(3)

	assert_eq(_weapon.get_projectiles().size(), 3, "der Zwilling wartet noch")
	_weapon.advance(79.0, [] as Array[TargetCandidate], WORLD)
	assert_eq(_weapon.get_projectiles().size(), 3)
	_weapon.advance(1.0, [] as Array[TargetCandidate], WORLD)
	assert_eq(_weapon.get_projectiles().size(), 4)


func test_the_twin_flies_8_degrees_off_and_is_marked() -> void:
	_use_effects(["twin_fire"] as Array[String])
	_shoot(3)

	_weapon.advance(80.0, [] as Array[TargetCandidate], WORLD)

	var twin := _weapon.get_projectiles()[3].flight
	assert_true(twin.is_twin)
	assert_eq(twin.lifesteal_coefficient, 0.3)
	assert_almost_eq(twin.velocity.angle(), deg_to_rad(8.0), 0.0001)


func test_the_twin_has_its_own_damage_roll() -> void:
	_use_effects(["twin_fire"] as Array[String])
	_shoot(3)
	_weapon.advance(80.0, [] as Array[TargetCandidate], WORLD)

	var projectiles := _weapon.get_projectiles()

	assert_ne(projectiles[2].flight.damage_roll, projectiles[3].flight.damage_roll)


func test_every_tenth_shot_with_ember_core_is_marked_and_explodes() -> void:
	_use_effects(["ember_core"] as Array[String])

	_shoot(10)

	var projectiles := _weapon.get_projectiles()
	for index in 9:
		assert_false(projectiles[index].flight.is_ember_core, "Schuss %d" % (index + 1))
	var ember := projectiles[9].flight
	assert_true(ember.is_ember_core)
	assert_eq(ember.explosion_radius, 90.0)


func test_an_ember_core_hits_the_enemies_around_the_impact_once() -> void:
	_use_effects(["ember_core"] as Array[String])
	_shoot(10)
	# Die ersten neun Feuerbälle fliegen weit weg; Gegner nur am Einschlag des zehnten.
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2(200.0, 500.0), 24.0),
		TargetCandidate.create("b", Vector2(260.0, 500.0), 24.0),
		TargetCandidate.create("far", Vector2(600.0, 500.0), 24.0),
	]

	var hits := _weapon.advance(200.0, enemies, WORLD)

	var hit_ids: Array[String] = []
	for hit in hits:
		hit_ids.append(hit.target_id)
	assert_eq(hit_ids.count("a"), 10, "alle zehn Feuerbälle treffen a direkt")
	assert_eq(hit_ids.count("b"), 1, "b nur durch die Explosion des Glutkerns")
	assert_false(hit_ids.has("far"))
