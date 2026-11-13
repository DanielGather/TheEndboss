extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.2 und 9.2): Das Grabfeld
# erscheint unter der Figur, 1,2 s Warnung ohne Schaden, dann 4 s aktiv, höchstens ein Treffer je
# Zone; alle 7 s (Phase 1), 6 s (Phase 2), 5 s (Phase 3), höchstens 5 Zonen zugleich. Ein Treffer
# zählt, wenn sich Zone und Figur berühren (Radius 110 plus Radius der Figur 18 = 128).

const PLAYER_POINT: Vector2 = Vector2(500.0, 500.0)
const STEP_MS: float = 100.0


func _config() -> GraveFieldConfig:
	return SoulShepherdFixture.gameplay_config().grave_field


func _player(point: Vector2 = PLAYER_POINT) -> CircleHitbox:
	return SoulShepherdFixture.player_at(point)


## `count` Schritte zu 100 ms mit der Figur auf diesem Punkt; gibt den Schaden zurück.
func _steps(
	field: GraveFieldAbility,
	count: int,
	point: Vector2 = PLAYER_POINT,
	phase: BossPhase.Phase = BossPhase.Phase.ONE
) -> float:
	var damage := 0.0
	for step in count:
		damage += field.advance(STEP_MS, _player(point), phase)
	return damage


func test_the_first_zone_comes_after_the_cooldown_of_phase_one() -> void:
	var field := GraveFieldAbility.create(_config(), 15.0)

	_steps(field, 69)
	assert_eq(field.get_zones().size(), 0)
	_steps(field, 1)
	assert_eq(field.get_zones().size(), 1)


func test_the_zone_appears_under_the_player_with_a_warning() -> void:
	var field := GraveFieldAbility.create(_config(), 15.0)

	_steps(field, 70)

	var zone := field.get_zones()[0]
	assert_eq(zone.position, PLAYER_POINT)
	assert_eq(zone.radius, 110.0)
	assert_eq(zone.state, HazardZone.State.WARNING)


func test_the_warning_does_no_damage() -> void:
	var field := GraveFieldAbility.create(_config(), 15.0)
	_steps(field, 70)

	# 1,1 s der Warnung (sie dauert 1,2 s).
	assert_eq(_steps(field, 11), 0.0)


func test_an_active_zone_hits_once() -> void:
	var field := GraveFieldAbility.create(_config(), 15.0)
	_steps(field, 70)

	assert_eq(_steps(field, 12), 15.0, "aktiv nach 1,2 s")
	assert_eq(_steps(field, 20), 0.0, "kein zweiter Treffer")


func test_the_hit_counts_when_zone_and_player_touch() -> void:
	var touching := GraveFieldAbility.create(_config(), 15.0)
	var apart := GraveFieldAbility.create(_config(), 15.0)
	_steps(touching, 70)
	_steps(apart, 70)

	assert_eq(_steps(touching, 12, PLAYER_POINT + Vector2(128.0, 0.0)), 15.0)
	assert_eq(_steps(apart, 12, PLAYER_POINT + Vector2(129.0, 0.0)), 0.0)


func test_the_zone_ends_after_warning_and_active_time() -> void:
	var field := GraveFieldAbility.create(_config(), 15.0)
	_steps(field, 70, Vector2(100.0, 100.0))

	# Warnung 1,2 s + aktiv 4 s = 5,2 s nach dem Erscheinen; die Figur bleibt weit weg.
	_steps(field, 51, Vector2(1500.0, 900.0))
	assert_eq(field.get_zones()[0].position, Vector2(100.0, 100.0))
	_steps(field, 1, Vector2(1500.0, 900.0))
	assert_eq(field.get_zones().size(), 0)


func test_the_cooldown_follows_the_phase() -> void:
	# In Phase 3 kommt die nächste Zone 5 s nach der ersten.
	var field := GraveFieldAbility.create(_config(), 15.0)
	_steps(field, 70, PLAYER_POINT, BossPhase.Phase.THREE)

	_steps(field, 49, Vector2(1500.0, 900.0), BossPhase.Phase.THREE)
	assert_eq(field.get_zones().size(), 1)
	_steps(field, 1, Vector2(1500.0, 900.0), BossPhase.Phase.THREE)
	assert_eq(field.get_zones().size(), 2)


func test_a_cooldown_multiplier_shortens_the_wait_for_the_next_zone() -> void:
	# Seelenhunger: Der Abstand, der beim Erscheinen der ersten Zone beginnt, ist 7 s × 0,5 = 3,5 s.
	var field := GraveFieldAbility.create(_config(), 15.0)
	for step in 70:
		field.advance(STEP_MS, _player(), BossPhase.Phase.ONE, 0.5)

	for step in 34:
		field.advance(STEP_MS, _player(Vector2(1500.0, 900.0)), BossPhase.Phase.ONE, 0.5)
	assert_eq(field.get_zones().size(), 1)
	field.advance(STEP_MS, _player(Vector2(1500.0, 900.0)), BossPhase.Phase.ONE, 0.5)
	assert_eq(field.get_zones().size(), 2)


func test_there_are_never_more_zones_than_max_zones() -> void:
	var config := _config()
	config.cooldown_s_by_phase = [0.1, 0.1, 0.1] as Array[float]
	config.max_zones = 2
	var field := GraveFieldAbility.create(config, 15.0)

	_steps(field, 10)

	assert_eq(field.get_zones().size(), 2)


func test_a_disabled_grave_field_never_appears() -> void:
	var config := _config()
	config.enabled = false
	var field := GraveFieldAbility.create(config, 15.0)

	_steps(field, 200)

	assert_eq(field.get_zones().size(), 0)


func test_the_damage_given_to_the_field_is_the_damage_of_a_hit() -> void:
	var field := GraveFieldAbility.create(_config(), 29.49)
	_steps(field, 70)

	assert_almost_eq(_steps(field, 12), 29.49, 0.0001)
	assert_almost_eq(field.get_damage(), 29.49, 0.0001)


func test_the_warning_fill_reaches_the_full_radius_exactly_after_the_warning() -> void:
	var field := GraveFieldAbility.create(_config(), 15.0)
	_steps(field, 70)

	assert_almost_eq(field.get_warning_progress(field.get_zones()[0]), 0.0, 0.0001)
	_steps(field, 6)
	assert_almost_eq(field.get_warning_progress(field.get_zones()[0]), 0.5, 0.0001)
	_steps(field, 6)
	assert_eq(field.get_zones()[0].state, HazardZone.State.ACTIVE)
	assert_eq(field.get_warning_progress(field.get_zones()[0]), 1.0)


func test_warnings_touching_a_circle_are_removed_active_zones_stay() -> void:
	# Ein Kreis mit Radius 70 um die Figur (Knochengefängnis): Die Zone von 7 s warnt bei 7 s und ist
	# bei 8,5 s aktiv. Nur die Warnung verschwindet; eine Warnung weit weg (1000 > 110 + 70) bleibt.
	var warning := GraveFieldAbility.create(_config(), 15.0)
	_steps(warning, 70)
	var active := GraveFieldAbility.create(_config(), 15.0)
	_steps(active, 85)
	var far := GraveFieldAbility.create(_config(), 15.0)
	_steps(far, 70, Vector2(1500.0, 500.0))

	var fields: Array[GraveFieldAbility] = [warning, active, far]
	for field in fields:
		field.remove_warnings_touching(PLAYER_POINT, 70.0)

	assert_eq(warning.get_zones().size(), 0)
	assert_eq(active.get_zones().size(), 1)
	assert_eq(far.get_zones().size(), 1)
