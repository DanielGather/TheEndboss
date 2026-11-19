extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.3): der Todesgriff. Werte der Config: ab
# Phase 2, erster Griff 3 s nach ihrem Beginn, Pause 14 s, Zielen 0,8 s, Kette mit Tempo 900 bis
# 900 weit, Spitze Radius 16, 10 Schaden, Fessel 2 s mit Spielraum 4, Todesstoß Radius 80 mit 60
# Schaden. Boss bei (400, 500), Figur (Radius 18) 400 weiter rechts: Die Kette trifft nach
# (400 − 16 − 18) / 900 = 0,41 s Flug.

const BOSS: Vector2 = Vector2(400.0, 500.0)
const TWO: BossPhase.Phase = BossPhase.Phase.TWO


## Schreibt jede Mechanik mit und lässt keinen Schaden durch (die Figur weicht immer aus).
class DodgingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


func _player(center: Vector2 = BOSS + Vector2(400.0, 0.0)) -> CircleHitbox:
	return CircleHitbox.create(center, 18.0)


func _step(
	grip: DeathGripAbility,
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase = TWO,
	may_start: bool = true,
	hit_filter: PlayerHitFilter = null
) -> float:
	return grip.advance(delta_ms, BOSS, player, phase, may_start, hit_filter)


## Ein Griff, der gerade zielt (Phase 2, 3 s vergangen).
func _aiming_grip() -> DeathGripAbility:
	var grip := DeathGripAbility.create(DeathGripConfig.new())
	_step(grip, 3000.0, _player())
	return grip


## Ein Griff, dessen Kette gerade die Figur gefesselt hat.
func _bound_grip() -> DeathGripAbility:
	var grip := _aiming_grip()
	_step(grip, 800.0, _player())
	_step(grip, 500.0, _player())
	return grip


func test_no_grip_in_phase_one() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())

	_step(grip, 60000.0, _player(), BossPhase.Phase.ONE)

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)


func test_the_first_grip_aims_three_seconds_into_phase_two_and_follows_the_player() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())
	_step(grip, 2999.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)

	_step(grip, 1.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)
	assert_true(grip.is_busy())
	assert_eq(grip.get_direction(), Vector2.RIGHT)

	_step(grip, 400.0, _player(BOSS + Vector2(0.0, 300.0)))

	assert_eq(grip.get_direction(), Vector2.DOWN, "die Linie folgt der Figur")
	assert_almost_eq(grip.get_aim_progress(), 0.5, 0.0001)


func test_the_chain_binds_the_player_it_hits() -> void:
	var grip := _aiming_grip()
	_step(grip, 800.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.FLYING)
	assert_eq(grip.get_origin(), BOSS)

	var damage := _step(grip, 500.0, _player())

	assert_eq(damage, 10.0)
	assert_eq(grip.get_state(), DeathGripAbility.State.BOUND)
	assert_true(grip.is_player_bound())
	var constraint := grip.get_constraint()
	assert_eq(constraint.center, BOSS + Vector2(400.0, 0.0))
	assert_eq(constraint.radius, 22.0, "Radius der Figur plus Spielraum 4")


func test_a_player_who_stays_bound_is_struck_after_two_seconds() -> void:
	var grip := _bound_grip()

	assert_eq(_step(grip, 1999.0, _player()), 0.0)
	assert_almost_eq(grip.get_hold_progress(), 0.9995, 0.0001)

	assert_eq(_step(grip, 1.0, _player()), 60.0)
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	assert_null(grip.get_constraint())


func test_a_player_who_blinked_out_is_free_and_safe() -> void:
	var grip := _bound_grip()
	var blinked := _player(BOSS + Vector2(400.0, 250.0))

	_step(grip, 100.0, blinked)

	assert_false(grip.is_player_bound())
	assert_null(grip.get_constraint())
	assert_eq(grip.get_state(), DeathGripAbility.State.BOUND, "der Todesstoß kommt trotzdem")
	assert_eq(_step(grip, 1900.0, blinked), 0.0, "250 weg, Radius 80 + 18")


func test_a_missed_chain_flies_its_range_and_the_pause_begins() -> void:
	var grip := _aiming_grip()
	_step(grip, 800.0, _player())
	var aside := _player(BOSS + Vector2(400.0, 100.0))

	assert_eq(_step(grip, 1000.0, aside), 0.0)

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	assert_almost_eq(grip.get_head(), BOSS + Vector2(900.0, 0.0), Vector2(0.0001, 0.0001))
	_step(grip, 13999.0, aside)
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	_step(grip, 1.0, aside)
	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)


func test_a_dodged_chain_does_not_bind() -> void:
	var grip := _aiming_grip()
	var filter := DodgingFilter.new()
	_step(grip, 800.0, _player(), TWO, true, filter)

	var damage := _step(grip, 500.0, _player(), TWO, true, filter)

	assert_eq(damage, 0.0)
	assert_eq(filter.mechanics, [CombatMechanic.Kind.DEATH_GRIP] as Array[CombatMechanic.Kind])
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)


func test_the_strike_goes_through_the_filter_as_its_own_mechanic() -> void:
	var grip := _bound_grip()
	var filter := DodgingFilter.new()

	assert_eq(_step(grip, 2000.0, _player(), TWO, true, filter), 0.0)
	assert_eq(filter.mechanics, [CombatMechanic.Kind.DEATH_STRIKE] as Array[CombatMechanic.Kind])


func test_a_due_grip_waits_while_another_ability_runs() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())

	_step(grip, 5000.0, _player(), TWO, false)
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)

	_step(grip, 16.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)
