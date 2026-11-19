extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4, neu nach Daniels Probelauf 19.11.2026):
# „Der Winter“. Werte der Config: ab Phase 3, die erste 2 s nach ihrem Beginn, Pause 11 s, 5 s
# Warnung, 85 % der Arena frieren, 35 % des vollen Lebens Schaden, danach liegt das Eis 4 s.
# Arena 1800 × 1013: Der freie Kreis hat sqrt(0,15 × 1800 × 1013 / π) = 295,06 Radius; die Figur
# (Radius 18) hat 200 Leben. Im Eis fliegen Frostblitze (eigene Tests: `test_frost_bolt_barrage`).

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const THREE: BossPhase.Phase = BossPhase.Phase.THREE


## Schreibt jede Mechanik mit und lässt keinen Schaden durch.
class RecordingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


func _nova() -> FrostNovaAbility:
	return FrostNovaAbility.create(FrostNovaConfig.new(), 200.0)


func _seeded(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _player(center: Vector2) -> CircleHitbox:
	return CircleHitbox.create(center, 18.0)


func _step(
	nova: FrostNovaAbility,
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase = THREE,
	may_start: bool = true,
	rng: RandomNumberGenerator = null
) -> float:
	var random := rng if rng != null else _seeded()
	return nova.advance(delta_ms, player, phase, may_start, ARENA_SIZE, random)


func test_no_nova_before_phase_three() -> void:
	var nova := _nova()

	_step(nova, 60000.0, _player(Vector2(100.0, 100.0)), BossPhase.Phase.TWO)

	assert_false(nova.is_busy())


func test_the_free_circle_lies_wholly_in_the_arena_and_has_fifteen_percent_of_it() -> void:
	for seed_value in 20:
		var nova := _nova()
		_step(nova, 2000.0, _player(Vector2(100.0, 100.0)), THREE, true, _seeded(seed_value))
		var center := nova.get_safe_center()
		var radius := nova.get_safe_radius()

		assert_almost_eq(radius, 295.06, 0.01)
		assert_between(center.x, radius, ARENA_SIZE.x - radius, str(seed_value))
		assert_between(center.y, radius, ARENA_SIZE.y - radius, str(seed_value))


func test_the_winter_warns_five_seconds_two_seconds_into_phase_three() -> void:
	var nova := _nova()
	_step(nova, 1999.0, _player(Vector2(100.0, 100.0)))
	assert_false(nova.is_busy())

	_step(nova, 1.0, _player(Vector2(100.0, 100.0)))
	assert_true(nova.is_busy())
	_step(nova, 2500.0, _player(Vector2(100.0, 100.0)))

	assert_almost_eq(nova.get_warning_progress(), 0.5, 0.0001)


func test_outside_the_circle_the_player_loses_35_percent_of_his_life() -> void:
	var nova := _nova()
	_step(nova, 2000.0, _player(Vector2.ZERO))
	var outside := _player(nova.get_safe_center() + Vector2(nova.get_safe_radius() + 1.0, 0.0))

	assert_eq(_step(nova, 5000.0, outside), 70.0, "35 % von 200")
	assert_true(nova.is_frozen(), "das Eis liegt noch")


func test_inside_the_circle_the_player_is_safe() -> void:
	var nova := _nova()
	_step(nova, 2000.0, _player(Vector2.ZERO))
	var inside := _player(nova.get_safe_center() + Vector2(nova.get_safe_radius() - 1.0, 0.0))

	assert_eq(_step(nova, 5000.0, inside), 0.0)


func test_after_the_ice_the_next_waits_the_cooldown() -> void:
	var nova := _nova()
	var player := _player(Vector2(100.0, 100.0))
	_step(nova, 2000.0, player)
	_step(nova, 5000.0, player)
	_step(nova, 4000.0, player)
	assert_false(nova.is_busy())

	_step(nova, 10999.0, player)
	assert_false(nova.is_busy())
	_step(nova, 1.0, player)
	assert_true(nova.is_busy())


func test_a_due_nova_waits_while_another_ability_runs() -> void:
	var nova := _nova()
	var player := _player(Vector2(100.0, 100.0))

	_step(nova, 5000.0, player, THREE, false)
	assert_false(nova.is_busy())

	_step(nova, 16.0, player)
	assert_true(nova.is_busy())


func test_the_ice_holds_four_seconds_and_the_boss_stays_busy() -> void:
	var nova := _nova()
	_step(nova, 2000.0, _player(Vector2.ZERO))
	var inside := _player(nova.get_safe_center())
	_step(nova, 5000.0, inside)

	_step(nova, 3999.0, inside)
	assert_true(nova.is_frozen())
	assert_true(nova.is_busy())
	assert_eq(nova.get_warning_progress(), 1.0, "volle Deckkraft, solange das Eis liegt")

	_step(nova, 1.0, inside)
	assert_false(nova.is_frozen())


func test_each_time_the_player_leaves_the_circle_on_the_ice_costs_35_percent() -> void:
	var nova := _nova()
	_step(nova, 2000.0, _player(Vector2.ZERO))
	var inside := _player(nova.get_safe_center())
	var outside := _player(nova.get_safe_center() + Vector2(nova.get_safe_radius() + 1.0, 0.0))
	assert_eq(_step(nova, 5000.0, inside), 0.0)

	assert_eq(_step(nova, 16.0, outside), 70.0, "hinaus")
	assert_eq(_step(nova, 16.0, outside), 0.0, "draußen bleiben kostet nichts weiter")
	assert_eq(_step(nova, 16.0, inside), 0.0, "zurück")
	assert_eq(_step(nova, 16.0, outside), 70.0, "wieder hinaus")


func test_whoever_was_hit_by_the_freeze_pays_again_only_after_coming_back_in() -> void:
	var nova := _nova()
	_step(nova, 2000.0, _player(Vector2.ZERO))
	var inside := _player(nova.get_safe_center())
	var outside := _player(nova.get_safe_center() + Vector2(nova.get_safe_radius() + 1.0, 0.0))
	assert_eq(_step(nova, 5000.0, outside), 70.0)

	assert_eq(_step(nova, 16.0, outside), 0.0)
	assert_eq(_step(nova, 16.0, inside), 0.0)
	assert_eq(_step(nova, 16.0, outside), 70.0)


func test_on_the_ice_frost_bolts_fly_and_go_through_the_filter() -> void:
	var nova := _nova()
	var filter := RecordingFilter.new()
	_step(nova, 2000.0, _player(Vector2.ZERO))
	var inside := _player(nova.get_safe_center())
	nova.advance(5000.0, inside, THREE, true, ARENA_SIZE, _seeded(), filter)
	assert_eq(nova.get_bolts().size(), 0, "eingefroren, der erste Blitz kommt 0,3 s später")

	nova.advance(300.0, inside, THREE, true, ARENA_SIZE, _seeded(), filter)
	assert_eq(nova.get_bolts().size(), 1)
	for step in 60:
		nova.advance(50.0, inside, THREE, true, ARENA_SIZE, _seeded(), filter)

	assert_true(filter.mechanics.has(CombatMechanic.Kind.FROST_BOLT))
	assert_false(filter.mechanics.has(CombatMechanic.Kind.FROST_NOVA), "im Kreis kein Frost")
