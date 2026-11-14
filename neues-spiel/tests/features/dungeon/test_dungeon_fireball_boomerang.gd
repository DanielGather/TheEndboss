extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Rang 3): Bumerang. Am Ende seiner Bahn (letzter Treffer, größte
# Reichweite, Rand der Welt) kehrt der Feuerball um, fliegt der Figur nach, trifft auf dem Rückweg
# mit 60 % Schaden (jeden Gegner höchstens einmal je Flug) und erlischt bei der Figur. Echte
# `FireballConfig` (Trefferradius 22,5); Feuerbälle mit 700 Einheiten pro Sekunde nach rechts.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const PLAYER: Vector2 = Vector2(100.0, 500.0)

var _weapon: DungeonFireball


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _boomerang_talents() -> FireballTalents:
	var effect := BoomerangEffect.new()
	effect.return_damage_percent = 60.0
	effect.catch_radius_px = 30.0
	return AbilityEffectTally.from_effects([effect] as Array[AbilityUpgradeEffect]).fireball_talents


func _flight(max_range_px: float = 0.0) -> FireballFlight:
	var flight := FireballFlight.launch(PLAYER, 0.0, 700.0, DamageRoll.create(10.0, false))
	flight.talents = _boomerang_talents()
	flight.max_range_px = max_range_px
	_weapon.launch_volley([flight] as Array[FireballFlight])
	return flight


func _enemy(id: String, x: float) -> TargetCandidate:
	return TargetCandidate.create(id, Vector2(x, 500.0), 24.0)


func test_without_the_talent_a_fireball_cannot_turn_back() -> void:
	var flight := FireballFlight.launch(PLAYER, 0.0, 700.0, DamageRoll.create(10.0, false))

	assert_false(flight.can_turn_back())


func test_a_fireball_turns_back_once_and_keeps_its_speed_on_the_way_back() -> void:
	var flight := FireballFlight.launch(Vector2(500.0, 500.0), 0.0, 700.0, null)
	flight.talents = _boomerang_talents()

	assert_true(flight.can_turn_back())
	flight.turn_back()
	flight.steer_toward(Vector2(500.0, 100.0))

	assert_false(flight.can_turn_back(), "nur einmal")
	assert_almost_eq(flight.velocity.x, 0.0, 0.001)
	assert_almost_eq(flight.velocity.y, -700.0, 0.001)


func test_the_last_hit_shows_the_impact_and_turns_the_fireball_back() -> void:
	var flight := _flight()

	var hits := _weapon.advance(
		100.0, [_enemy("1", 200.0)] as Array[TargetCandidate], WORLD, PLAYER
	)

	assert_eq(hits.size(), 1)
	assert_eq(_weapon.get_impacts().size(), 1)
	assert_eq(_weapon.get_projectiles().size(), 1, "fliegt weiter")
	assert_true(flight.is_returning)


func test_on_the_way_back_it_hits_another_enemy_with_60_percent() -> void:
	var flight := _flight()
	var enemies: Array[TargetCandidate] = [_enemy("1", 300.0)]
	_weapon.advance(300.0, enemies, WORLD, PLAYER)
	assert_true(flight.is_returning)

	enemies = [_enemy("1", 300.0), _enemy("2", 250.0)]
	var hits := _weapon.advance(50.0, enemies, WORLD, PLAYER)

	assert_eq(hits.size(), 1, "der schon getroffene zählt nicht noch einmal")
	assert_eq(hits[0].target_id, "2")
	assert_almost_eq(hits[0].amount, 6.0, 0.0001)
	assert_eq(_weapon.get_projectiles().size(), 0, "der Rückweg endet am ersten Treffer")


func test_at_its_greatest_range_it_turns_back_and_goes_out_at_the_player() -> void:
	var flight := _flight(350.0)

	_weapon.advance(500.0, [] as Array[TargetCandidate], WORLD, PLAYER)
	assert_true(flight.is_returning, "350 geflogen")
	assert_eq(_weapon.get_impacts().size(), 0, "kein Einschlag an der Wende ohne Treffer")
	for _frame in 10:
		_weapon.advance(100.0, [] as Array[TargetCandidate], WORLD, PLAYER)

	assert_eq(_weapon.get_projectiles().size(), 0, "bei der Figur erloschen")
	assert_eq(_weapon.get_impacts().size(), 0)


func test_at_the_edge_of_the_world_it_turns_back_instead_of_ending() -> void:
	var flight := _flight()

	for _frame in 50:
		_weapon.advance(100.0, [] as Array[TargetCandidate], WORLD, PLAYER)
		if flight.is_returning:
			break

	assert_true(flight.is_returning)
	assert_eq(_weapon.get_projectiles().size(), 1)


func test_the_effect_checks_itself_and_names_its_values() -> void:
	var effect := BoomerangEffect.new()
	var broken := BoomerangEffect.new()
	broken.catch_radius_px = 0.0

	assert_eq(effect.validate(), [] as Array[String])
	assert_false(broken.validate().is_empty())
	assert_eq(
		effect.describe_strength(UpgradeStrengthTexts.new()),
		"Kehrt um und trifft auf dem Rückweg mit 60 % Schaden"
	)
