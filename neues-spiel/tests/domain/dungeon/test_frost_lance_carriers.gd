extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4, Etappe B2): die Entwicklungen der Frostlanze.
# Eisspiegel werfen jede Lanze mit, auf dasselbe Ziel; Eisregen lässt jede n-te Lanze auf den
# kältesten Gegner fallen; Kältestau sammelt Würfe und lässt sie im Takt gemeinsam fliegen. Je
# Talent-Form (keine, Eisspeer-Fächer gibt es über die Projektile) bleibt die volle Gestalt.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const LANCE_EVOLUTIONS: Array[String] = ["lance_ice_mirror", "lance_cold_store", "lance_ice_rain"]

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


func _stats(evolution_id: String) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect]
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func _enemy(enemy_id: String, at: Vector2, cold: float = 0.0, hp: float = 10.0) -> TargetCandidate:
	var enemy := TargetCandidate.create(enemy_id, at)
	enemy.cold = cold
	enemy.hp = hp
	return enemy


func test_a_frost_lance_run_gets_the_three_lance_evolutions_and_their_completions() -> void:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		DungeonAbility.Id.FROST_LANCE,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.evolutions.extra_spell_rank = 5
	var offer := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	)
	assert_eq(offer, LANCE_EVOLUTIONS)

	var completions: Dictionary[String, String] = {
		"lance_ice_mirror": "lance_mirror_hall",
		"lance_cold_store": "lance_lance_wall",
		"lance_ice_rain": "lance_blizzard",
	}
	for evolution_id in completions:
		var completion := _abilities.get_upgrade(completions[evolution_id])
		assert_eq(completion.completes_evolution_id, evolution_id)
		assert_eq(completion.scope, AbilityUpgradeOption.Scope.FROST_LANCE)
		assert_true((completion.effect as SpellEvolutionEffect).is_completion)


func test_ice_mirrors_throw_every_lance_at_the_same_target() -> void:
	for evolution_id: String in ["lance_ice_mirror", "lance_mirror_hall"]:
		var stats := _stats(evolution_id)
		var mirror := stats.spell_evolution
		var aim := _enemy("aim", Vector2(300.0, 0.0))
		var near_a_mirror := _enemy("near", Vector2(0.0, -60.0))
		var enemies: Array[TargetCandidate] = [near_a_mirror, aim]

		var flights := FireballCarriers.new().on_throw(
			stats, Vector2.ZERO, enemies, _rng(), Rect2(), aim
		)

		assert_eq(flights.size(), mirror.count * stats.projectiles.size(), evolution_id)
		for flight in flights:
			assert_true(flight.is_carrier)
			assert_almost_eq(flight.position.length(), mirror.radius_px, 0.001)
			var toward_aim := flight.position.direction_to(aim.position)
			assert_almost_eq(flight.velocity.normalized().dot(toward_aim), 1.0, 0.01)
			assert_almost_eq(
				flight.damage_roll.damage, stats.damage_per_hit * mirror.get_damage_factor(), 0.001
			)


func test_ice_rain_falls_on_the_coldest_enemy_frozen_first() -> void:
	var stats := _stats("lance_blizzard")
	var warm_strong := _enemy("warm", Vector2(100.0, 0.0), 0.0, 999.0)
	var chilled := _enemy("chilled", Vector2(150.0, 0.0), 40.0)
	var enemies: Array[TargetCandidate] = [warm_strong, chilled]

	var flights := FireballCarriers.new().on_throw(stats, Vector2.ZERO, enemies, _rng())

	assert_false(flights.is_empty())
	assert_eq(Targeting.find_coldest_in_radius(Vector2.ZERO, enemies, 450.0), chilled)
	var frozen := _enemy("frozen", Vector2(200.0, 0.0))
	frozen.is_frozen = true
	enemies.append(frozen)
	assert_eq(Targeting.find_coldest_in_radius(Vector2.ZERO, enemies, 450.0), frozen)


func test_ice_rain_falls_every_third_lance() -> void:
	var stats := _stats("lance_ice_rain")
	var carriers := FireballCarriers.new()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100.0, 0.0))]
	var falling := 0

	for _throw in 6:
		falling += carriers.on_throw(stats, Vector2.ZERO, enemies, _rng()).size()

	assert_eq(falling, 2 * stats.projectiles.size())


func test_cold_store_collects_throws_up_to_its_cap_and_lets_them_fly_together() -> void:
	var stats := _stats("lance_cold_store")
	var store := stats.spell_evolution
	var carriers := FireballCarriers.new()
	for _throw in store.count + 3:
		assert_true(carriers.store_throw(store))
	assert_eq(carriers.get_stored_count(), store.count, "Würfe über der Grenze verfallen")
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(100.0, 0.0)), _enemy("b", Vector2(0.0, 120.0))
	]

	var flights := carriers.release_stored(1.0, stats, Vector2.ZERO, enemies, _rng())

	assert_eq(flights.size(), store.count * stats.projectiles.size())
	assert_eq(carriers.get_stored_count(), 0)
	for flight in flights:
		assert_false(flight.is_carrier, "gesammelte Würfe sind eigene Würfe")
		assert_almost_eq(
			flight.damage_roll.damage, stats.damage_per_hit * store.get_damage_factor(), 0.001
		)
	var hit_ids: Dictionary[String, bool] = {}
	for flight in flights:
		var target := "a" if absf(flight.velocity.angle()) < 0.5 else "b"
		hit_ids[target] = true
	assert_eq(hit_ids.size(), 2, "verschiedene Ziele")


func test_cold_store_waits_for_its_interval_and_for_a_target() -> void:
	var stats := _stats("lance_cold_store")
	var store := stats.spell_evolution
	var carriers := FireballCarriers.new()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100.0, 0.0))]
	carriers.store_throw(store)
	assert_eq(carriers.release_stored(1.0, stats, Vector2.ZERO, [], _rng()).size(), 0)
	assert_false(carriers.release_stored(1.0, stats, Vector2.ZERO, enemies, _rng()).is_empty())

	carriers.store_throw(store)
	var early := carriers.release_stored(
		store.interval_ms - 10.0, stats, Vector2.ZERO, enemies, _rng()
	)
	assert_eq(early.size(), 0)
	var later := carriers.release_stored(20.0, stats, Vector2.ZERO, enemies, _rng())
	assert_false(later.is_empty())


func test_other_spells_are_not_stored() -> void:
	assert_false(FireballCarriers.new().store_throw(_evolution("fireball_salvo")))
	assert_false(FireballCarriers.new().store_throw(null))


func test_mirrors_and_stored_lances_show_as_markers() -> void:
	var carriers := FireballCarriers.new()
	var mirrors := _evolution("lance_mirror_hall")
	assert_eq(carriers.get_markers(Vector2.ZERO, mirrors).size(), mirrors.count)
	var store := _evolution("lance_cold_store")
	carriers.store_throw(store)
	carriers.store_throw(store)
	var markers := carriers.get_markers(Vector2.ZERO, store)
	assert_eq(markers.size(), 2)
	assert_eq(markers[0].kind, CarrierMarker.Kind.STORED_LANCE)
	assert_eq(carriers.get_markers(Vector2.ZERO, _evolution("fireball_fire_ring")).size(), 0)
