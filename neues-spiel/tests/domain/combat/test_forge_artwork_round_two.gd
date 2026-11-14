extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 2, 15.11.2026): Glutsprung, Aschenwirbel und Glutherz im
# Lauf. Echte Werte: Glutsprung 3 Sprünge in Reichweite 250 alle 70 ms, höchstens 8 Ketten;
# Aschenwirbel Radius 140, 0,4 s, 420 je Sekunde, 2 s Wartezeit; Glutherz 25 % Chance, 3 %
# Heilung, Funken mit 520 je Sekunde, angekommen ab 20 Abstand.

const POOL_PATH: String = "res://src/config/crafting/forge_artwork_effect_pool.tres"

var _leap_def: EmberLeapEffectDef
var _vortex_def: AshVortexEffectDef
var _heart_def: EmberHeartEffectDef


func before_all() -> void:
	var pool := load(POOL_PATH) as ArtworkEffectPool
	_leap_def = pool.get_effect("ember_leap") as EmberLeapEffectDef
	_vortex_def = pool.get_effect("ash_vortex") as AshVortexEffectDef
	_heart_def = pool.get_effect("ember_heart") as EmberHeartEffectDef


func _target(target_id: String, position: Vector2, radius: float = 10.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, position, radius)


# Glutsprung


func test_a_chain_hops_to_the_nearest_targets_one_after_another() -> void:
	var leap := EmberLeap.create(_leap_def)
	var targets: Array[TargetCandidate] = [
		_target("a", Vector2(100.0, 0.0)),
		_target("b", Vector2(300.0, 0.0)),
		_target("c", Vector2(500.0, 0.0)),
		_target("d", Vector2(700.0, 0.0)),
	]
	leap.trigger(Vector2.ZERO)

	assert_eq(leap.advance(50.0, targets).size(), 0, "erst nach 70 ms")
	var first := leap.advance(20.0, targets)
	assert_eq(first.size(), 1)
	assert_eq(first[0].target_id, "a")
	assert_eq(first[0].from, Vector2.ZERO)
	assert_eq(leap.advance(70.0, targets)[0].target_id, "b")
	assert_eq(leap.advance(70.0, targets)[0].target_id, "c")
	assert_eq(leap.advance(70.0, targets).size(), 0, "nach 3 Sprüngen ist Schluss")
	assert_eq(leap.get_chain_count(), 0)


func test_a_chain_ends_without_a_new_target_in_range() -> void:
	var leap := EmberLeap.create(_leap_def)
	var targets: Array[TargetCandidate] = [_target("a", Vector2(100.0, 0.0))]
	leap.trigger(Vector2.ZERO)

	assert_eq(leap.advance(70.0, targets).size(), 1)
	assert_eq(leap.advance(70.0, targets).size(), 0, "a ist schon getroffen")
	leap.trigger(Vector2.ZERO)
	assert_eq(leap.advance(70.0, [_target("far", Vector2(300.0, 0.0))]).size(), 0, "zu weit")
	assert_eq(leap.get_chain_count(), 0)


func test_at_most_eight_chains_run_at_once() -> void:
	var leap := EmberLeap.create(_leap_def)

	for _kill in 12:
		leap.trigger(Vector2.ZERO)

	assert_eq(leap.get_chain_count(), 8)


# Aschenwirbel


func test_the_vortex_pulls_targets_in_its_radius_towards_the_center() -> void:
	var vortex := AshVortex.create(_vortex_def)
	var targets: Array[TargetCandidate] = [
		_target("near", Vector2(100.0, 0.0)), _target("far", Vector2(200.0, 0.0))
	]

	assert_true(vortex.trigger(Vector2.ZERO))
	var pulls := vortex.advance(100.0, targets)

	assert_eq(pulls.size(), 1, "200 liegt außerhalb von 140")
	assert_almost_eq(pulls["near"].x, -42.0, 0.0001, "420 je Sekunde, 0,1 s")
	vortex.advance(300.0, targets)
	assert_false(vortex.is_active(), "nach 0,4 s vorbei")


func test_the_vortex_never_pulls_past_the_center() -> void:
	var vortex := AshVortex.create(_vortex_def)
	vortex.trigger(Vector2.ZERO)

	var pulls := vortex.advance(300.0, [_target("near", Vector2(30.0, 0.0))])

	assert_almost_eq(pulls["near"].x, -30.0, 0.0001)


func test_the_vortex_waits_two_seconds_before_the_next_one() -> void:
	var vortex := AshVortex.create(_vortex_def)
	vortex.trigger(Vector2.ZERO)

	vortex.advance(1900.0, [] as Array[TargetCandidate])
	assert_false(vortex.trigger(Vector2.ZERO), "noch 0,1 s Wartezeit")
	vortex.advance(100.0, [] as Array[TargetCandidate])
	assert_true(vortex.trigger(Vector2.ZERO))


# Glutherz


func test_a_kill_drops_a_spark_below_the_chance() -> void:
	var heart := EmberHeart.create(_heart_def)

	assert_false(heart.on_kill(Vector2.ZERO, 0.25), "25 % Chance: 0,25 ist schon daneben")
	assert_true(heart.on_kill(Vector2(100.0, 0.0), 0.1))
	assert_eq(heart.get_sparks().size(), 1)


func test_an_arriving_spark_heals_three_percent() -> void:
	var heart := EmberHeart.create(_heart_def)
	heart.on_kill(Vector2(100.0, 0.0), 0.0)

	assert_eq(heart.advance(100.0, Vector2.ZERO), 0.0, "52 weit geflogen, noch 48 entfernt")
	assert_almost_eq(heart.advance(100.0, Vector2.ZERO), 0.03, 0.0001)
	assert_eq(heart.get_sparks().size(), 0)


func test_the_round_two_descriptions_fill_their_placeholders() -> void:
	assert_string_contains(_leap_def.describe(), "bis zu 3-mal")
	assert_string_contains(_leap_def.describe(), "80 %")
	assert_string_contains(_vortex_def.describe(), "0,4 s")
	assert_string_contains(_heart_def.describe(), "25 % Chance")
	assert_string_contains(_heart_def.describe(), "3 % deines vollen Lebens")
