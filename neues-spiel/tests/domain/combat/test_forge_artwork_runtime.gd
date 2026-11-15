extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 1; Änderungen mit Daniel vom 14.11.2026): Hitzestau,
# Glutorbit und Rachefeuer im Lauf. Echte Werte: Hitzestau +4 % je Sekunde bis +60 %; Glutorbit 3
# Steine auf Radius 140, Stein-Radius 14, 0,4 s je Gegner; Rachefeuer bis Radius 400 in 0,45 s,
# einmal unter 70 % und einmal unter 30 % Leben je Lauf. Runde 2 steht in
# `test_forge_artwork_round_two.gd`, Runde 3 in `test_forge_artwork_round_three.gd`; der Pool-Test
# hier deckt alle Effekte ab.

const POOL_PATH: String = "res://src/config/crafting/forge_artwork_effect_pool.tres"

var _pool: ArtworkEffectPool
var _heat_def: HeatBuildUpEffectDef
var _orbit_def: EmberOrbitEffectDef
var _ring_def: RetaliationRingEffectDef


func before_all() -> void:
	_pool = load(POOL_PATH) as ArtworkEffectPool
	_heat_def = _pool.get_effect("heat_build_up") as HeatBuildUpEffectDef
	_orbit_def = _pool.get_effect("ember_orbit") as EmberOrbitEffectDef
	_ring_def = _pool.get_effect("retaliation_ring") as RetaliationRingEffectDef


func _target(target_id: String, position: Vector2, radius: float = 10.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, position, radius)


# Hitzestau


func test_heat_grows_per_second_without_a_hit_up_to_its_cap() -> void:
	var heat := HeatBuildUp.create(_heat_def)

	heat.tick(5000.0)
	assert_almost_eq(heat.get_damage_factor(), 1.2, 0.0001, "5 s mal 4 %")
	heat.tick(60000.0)
	assert_almost_eq(heat.get_damage_factor(), 1.6, 0.0001, "höchstens +60 %")
	assert_almost_eq(heat.get_fraction(), 1.0, 0.0001)


func test_a_hit_resets_the_heat_and_without_the_effect_nothing_changes() -> void:
	var heat := HeatBuildUp.create(_heat_def)
	heat.tick(5000.0)

	heat.reset()

	assert_eq(heat.get_damage_factor(), 1.0)
	assert_eq(HeatBuildUp.create(null).get_damage_factor(), 1.0)


func test_after_a_hit_the_heat_waits_five_seconds_before_it_rises_again() -> void:
	var heat := HeatBuildUp.create(_heat_def)
	heat.tick(5000.0)
	heat.reset()

	heat.tick(4000.0)
	assert_eq(heat.get_damage_factor(), 1.0, "noch in der Pause")
	heat.tick(2000.0)
	assert_almost_eq(heat.get_damage_factor(), 1.04, 0.0001, "1 s nach der Pause: +4 %")
	assert_string_contains(_heat_def.describe(), "erst nach 5 s")


func test_the_offense_multiplies_every_hit_by_the_heat() -> void:
	var effect_set := ArtworkEffectSet.from_grid(
		[GridItemEntry.create("a", "copper_gloves", 0, 0, 0)] as Array[GridItemEntry],
		{"a": "heat_build_up"} as Dictionary[String, String],
		ArtworkEffectPool.new(),
		_pool
	)
	var offense := ArtworkOffense.create(effect_set)
	offense.tick(10000.0)

	assert_true(offense.has_any())
	assert_almost_eq(offense.amplify("x", 10.0, false), 14.0, 0.0001)
	offense.on_player_damaged(0.9)
	assert_eq(offense.amplify("x", 10.0, false), 10.0)
	offense.tick(5000.0)
	assert_eq(offense.amplify("x", 10.0, false), 10.0, "Pause nach dem Treffer")


# Glutorbit


func test_a_stone_hits_a_target_it_touches_once_per_cooldown() -> void:
	var orbit := EmberOrbit.create(_orbit_def)
	# Der erste Stein steht bei Winkel 0: 140 rechts der Mitte.
	var targets: Array[TargetCandidate] = [_target("near", Vector2(140.0, 0.0))]

	assert_eq(orbit.advance(0.0, Vector2.ZERO, targets), ["near"] as Array[String])
	assert_eq(orbit.advance(100.0, Vector2.ZERO, targets), [] as Array[String], "Sperrzeit")


func test_the_stones_are_spread_evenly_on_the_circle() -> void:
	var orbit := EmberOrbit.create(_orbit_def)

	var stones := orbit.get_stone_positions(Vector2.ZERO)

	assert_eq(stones.size(), 3)
	for stone in stones:
		assert_almost_eq(stone.length(), 140.0, 0.001)


func test_a_far_target_is_not_hit() -> void:
	var orbit := EmberOrbit.create(_orbit_def)
	var targets: Array[TargetCandidate] = [_target("far", Vector2(400.0, 0.0))]

	assert_eq(orbit.advance(16.0, Vector2.ZERO, targets), [] as Array[String])


# Rachefeuer


func test_the_ring_grows_and_hits_each_target_once() -> void:
	var ring := RetaliationRing.create(_ring_def)
	var targets: Array[TargetCandidate] = [
		_target("near", Vector2(80.0, 0.0)), _target("far", Vector2(380.0, 0.0))
	]

	assert_true(ring.trigger(Vector2.ZERO, 0.6))
	assert_eq(ring.advance(100.0, targets), ["near"] as Array[String], "Radius 88,9")
	assert_eq(ring.advance(350.0, targets), ["far"] as Array[String], "Radius 400")
	assert_false(ring.is_active())


func test_each_threshold_triggers_once_per_run() -> void:
	var ring := RetaliationRing.create(_ring_def)

	assert_false(ring.trigger(Vector2.ZERO, 0.8), "über 70 %")
	assert_true(ring.trigger(Vector2.ZERO, 0.65), "unter 70 %")
	ring.advance(1000.0, [] as Array[TargetCandidate])
	assert_false(ring.trigger(Vector2.ZERO, 0.5), "70 % ist verbraucht, auch nach Heilen")
	assert_true(ring.trigger(Vector2.ZERO, 0.25), "unter 30 %")
	ring.advance(1000.0, [] as Array[TargetCandidate])
	assert_false(ring.trigger(Vector2.ZERO, 0.1), "beide verbraucht")


func test_falling_below_both_thresholds_at_once_starts_one_ring_and_uses_both() -> void:
	var ring := RetaliationRing.create(_ring_def)

	assert_true(ring.trigger(Vector2.ZERO, 0.2))
	ring.advance(1000.0, [] as Array[TargetCandidate])
	assert_false(ring.trigger(Vector2.ZERO, 0.1))


func test_the_ring_description_names_the_thresholds() -> void:
	assert_string_contains(_ring_def.describe(), "unter 70 % und 30 %")
	assert_string_contains(_ring_def.describe(), "500 %")


func test_the_real_forge_pool_has_the_ten_effects_with_their_weights() -> void:
	assert_eq(_pool.validate(), [] as Array[String])
	assert_almost_eq(_pool.get_chance("heat_build_up"), 10.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("ember_orbit"), 8.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("retaliation_ring"), 8.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("ember_leap"), 8.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("ash_vortex"), 6.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("ember_heart"), 8.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("fire_nova"), 6.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("last_spark"), 2.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("phase_ember"), 6.0 / 66.0, 0.0001)
	assert_almost_eq(_pool.get_chance("mirror_image"), 4.0 / 66.0, 0.0001)
