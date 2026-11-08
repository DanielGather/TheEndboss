extends GutTest

# Neu (die Referenz hat keine Tests zu AbilityController.ts): der Treffer eines Feuerballs in einer
# Menge von Gegnern im Dungeon (`advanceProjectiles`): der erste noch nicht getroffene Gegner der
# Liste, dessen Kreis den Feuerball berührt; Durchschlag ("Durchschlag", `pierceHitsRemaining`) und
# Explosion ("Explosionsradius", Flächenschaden an allen anderen im Radius, ohne Krit-Flag).

const HIT_RADIUS: float = 22.5


func _flight(damage: float = 10.0, is_crit: bool = false) -> FireballFlight:
	return FireballFlight.launch(
		Vector2(100.0, 100.0), 0.0, 700.0, DamageRoll.create(damage, is_crit)
	)


func _enemy(enemy_id: String, x: float, y: float = 100.0, radius: float = 24.0) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, Vector2(x, y), radius)


func test_no_enemy_in_reach_is_no_strike() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", 146.6)]

	assert_null(_flight().strike_crowd(enemies, HIT_RADIUS))


func test_an_enemy_whose_circle_touches_is_struck_with_the_rolled_damage() -> void:
	# 22,5 + 24 = 46,5: Abstand 46,5 trifft.
	var enemies: Array[TargetCandidate] = [_enemy("a", 146.5)]

	var strike := _flight(10.0, true).strike_crowd(enemies, HIT_RADIUS)

	assert_not_null(strike)
	assert_eq(strike.hits.size(), 1)
	assert_eq(strike.hits[0].target_id, "a")
	assert_eq(strike.hits[0].amount, 10.0)
	assert_true(strike.hits[0].is_crit)
	assert_true(strike.ends_flight, "ohne Durchschlag ist er danach weg")


func test_the_first_touching_enemy_of_the_list_is_struck_not_the_nearest() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("far", 140.0), _enemy("near", 101.0)]

	assert_eq(_flight().strike_crowd(enemies, HIT_RADIUS).hits[0].target_id, "far")


func test_with_piercing_it_flies_on_and_never_strikes_the_same_enemy_twice() -> void:
	var flight := _flight()
	flight.pierce_hits_remaining = 1
	var enemies: Array[TargetCandidate] = [_enemy("a", 110.0), _enemy("b", 120.0)]

	var first := flight.strike_crowd(enemies, HIT_RADIUS)
	assert_eq(first.hits[0].target_id, "a")
	assert_false(first.ends_flight)
	assert_eq(flight.pierce_hits_remaining, 0)

	var second := flight.strike_crowd(enemies, HIT_RADIUS)
	assert_eq(second.hits[0].target_id, "b")
	assert_true(second.ends_flight)


func test_an_enemy_already_struck_is_no_strike_again() -> void:
	var flight := _flight()
	flight.pierce_hits_remaining = 3
	var enemies: Array[TargetCandidate] = [_enemy("a", 110.0)]
	flight.strike_crowd(enemies, HIT_RADIUS)

	assert_null(flight.strike_crowd(enemies, HIT_RADIUS))
	assert_eq(flight.pierce_hits_remaining, 2)


func test_an_explosion_hits_every_other_enemy_in_its_radius_with_its_share() -> void:
	# Radius 80 um den Feuerball (100, 100), Gegnerradius zählt mit: 80 + 24 = 104.
	var flight := _flight(10.0, true)
	flight.explosion_radius = 80.0
	flight.explosion_damage_multiplier = 0.6
	var enemies: Array[TargetCandidate] = [
		_enemy("struck", 120.0), _enemy("near", 204.0), _enemy("far", 204.1)
	]

	var strike := flight.strike_crowd(enemies, HIT_RADIUS)

	assert_eq(strike.hits.size(), 2)
	assert_eq(strike.hits[1].target_id, "near")
	assert_almost_eq(strike.hits[1].amount, 6.0, 0.0001)
	assert_false(strike.hits[1].is_crit, "Flächenschaden ohne Krit-Flag")


func test_without_an_explosion_radius_there_is_no_splash() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", 110.0), _enemy("b", 115.0)]

	assert_eq(_flight().strike_crowd(enemies, HIT_RADIUS).hits.size(), 1)


func test_the_hit_radius_comes_from_the_parameter() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", 140.0, 100.0, 10.0)]

	assert_null(_flight().strike_crowd(enemies, 29.9))
	assert_not_null(_flight().strike_crowd(enemies, 30.0))


func test_the_main_hit_carries_the_lifesteal_coefficient_of_the_flight() -> void:
	var flight := _flight()
	flight.lifesteal_coefficient = 0.3
	var enemies: Array[TargetCandidate] = [_enemy("a", 146.5)]

	var strike := flight.strike_crowd(enemies, HIT_RADIUS)

	assert_eq(strike.hits[0].lifesteal_coefficient, 0.3)


func test_the_splash_carries_its_own_lifesteal_coefficient() -> void:
	var flight := _flight()
	flight.explosion_radius = 90.0
	flight.explosion_lifesteal_coefficient = 0.3
	var enemies: Array[TargetCandidate] = [_enemy("a", 146.5), _enemy("b", 200.0)]

	var strike := flight.strike_crowd(enemies, HIT_RADIUS)

	assert_eq(strike.hits[0].lifesteal_coefficient, 1.0, "der direkte Treffer bleibt voll")
	assert_eq(strike.hits[1].lifesteal_coefficient, 0.3)
