extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4): die Frostnova. Werte der Config: ab
# Phase 3, die erste 2 s nach ihrem Beginn, Pause 11 s, Warnung 1,4 s, Radius 260, 40 Schaden.
# Boss bei (900, 500); die Figur hat Radius 18, sie wird getroffen bis 260 + 18 = 278 Abstand.

const BOSS: Vector2 = Vector2(900.0, 500.0)
const THREE: BossPhase.Phase = BossPhase.Phase.THREE


func _player(offset: Vector2) -> CircleHitbox:
	return CircleHitbox.create(BOSS + offset, 18.0)


func _step(
	nova: FrostNovaAbility,
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase = THREE,
	may_start: bool = true,
	boss_position: Vector2 = BOSS
) -> float:
	return nova.advance(delta_ms, boss_position, player, phase, may_start)


func test_no_nova_before_phase_three() -> void:
	var nova := FrostNovaAbility.create(FrostNovaConfig.new())

	_step(nova, 60000.0, _player(Vector2(100.0, 0.0)), BossPhase.Phase.TWO)

	assert_false(nova.is_busy())


func test_the_nova_warns_two_seconds_into_phase_three_and_hits_inside() -> void:
	var nova := FrostNovaAbility.create(FrostNovaConfig.new())
	var inside := _player(Vector2(277.0, 0.0))
	_step(nova, 1999.0, inside)
	assert_false(nova.is_busy())

	_step(nova, 1.0, inside)
	assert_true(nova.is_busy())
	assert_eq(nova.get_center(), BOSS)
	_step(nova, 700.0, inside)
	assert_almost_eq(nova.get_warning_progress(), 0.5, 0.0001)

	assert_eq(_step(nova, 700.0, inside), 40.0)
	assert_false(nova.is_busy())


func test_a_player_who_left_the_circle_is_safe() -> void:
	var nova := FrostNovaAbility.create(FrostNovaConfig.new())
	_step(nova, 2000.0, _player(Vector2(100.0, 0.0)))

	assert_eq(_step(nova, 1400.0, _player(Vector2(279.0, 0.0))), 0.0)


func test_the_circle_stays_where_it_began() -> void:
	var nova := FrostNovaAbility.create(FrostNovaConfig.new())
	var player := _player(Vector2(200.0, 0.0))
	_step(nova, 2000.0, player)

	var damage := _step(nova, 1400.0, player, THREE, true, BOSS + Vector2(-500.0, 0.0))

	assert_eq(damage, 40.0, "der Kreis bleibt bei (900, 500)")


func test_after_the_freeze_the_next_waits_the_cooldown() -> void:
	var nova := FrostNovaAbility.create(FrostNovaConfig.new())
	var far := _player(Vector2(600.0, 0.0))
	_step(nova, 2000.0, far)
	_step(nova, 1400.0, far)

	_step(nova, 10999.0, far)
	assert_false(nova.is_busy())
	_step(nova, 1.0, far)
	assert_true(nova.is_busy())


func test_a_due_nova_waits_while_another_ability_runs() -> void:
	var nova := FrostNovaAbility.create(FrostNovaConfig.new())
	var far := _player(Vector2(600.0, 0.0))

	_step(nova, 5000.0, far, THREE, false)
	assert_false(nova.is_busy())

	_step(nova, 16.0, far)
	assert_true(nova.is_busy())
