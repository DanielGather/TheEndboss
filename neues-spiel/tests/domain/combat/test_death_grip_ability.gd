extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.3, neu nach Daniels Probelauf 19.11.2026):
# der Todesgriff. Werte der Config: ab Phase 2, erster Griff 3 s nach ihrem Beginn, Pause 14 s,
# Zielen 0,8 s, dann hängt die Kette garantiert. Sie zieht mit 110 je Sekunde, Spielraum 6,
# Kettenglied 40 Leben (Radius 26). Boss bei (400, 500) mit Radius 60, Figur (Radius 18) 400
# weiter rechts: Bis zur Berührung sind es 400 − 78 = 322, also gut 2,9 s Zug. Seit Daniels Wunsch
# vom 21.11.2026 macht die hängende Kette 10 Schaden je Sekunde, in Takten von 0,5 s (5 je Takt).
# Die Fessel der Wut mit mehreren Ketten: test_death_grip_root.gd.

const BOSS: Vector2 = Vector2(400.0, 500.0)
const TWO: BossPhase.Phase = BossPhase.Phase.TWO


## Schreibt jede Mechanik mit und lässt keinen Schaden durch (die Figur weicht immer aus).
class DodgingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


func _boss() -> CircleHitbox:
	return CircleHitbox.create(BOSS, 60.0)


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
	return grip.advance(delta_ms, _boss(), player, phase, may_start, hit_filter)


## Ein Griff, dessen Kette gerade an der Figur hängt (Phase 2, 3 s und 0,8 s vergangen).
func _bound_grip(
	multiplier: float = 1.0, at: Vector2 = BOSS + Vector2(400.0, 0.0)
) -> DeathGripAbility:
	var grip := DeathGripAbility.create(DeathGripConfig.new(), multiplier)
	_step(grip, 3000.0, _player(at))
	_step(grip, 800.0, _player(at))
	return grip


func test_no_grip_in_phase_one() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())

	_step(grip, 60000.0, _player(), BossPhase.Phase.ONE)

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)


func test_the_line_aims_three_seconds_into_phase_two_and_follows_the_player() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())
	_step(grip, 2999.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)

	_step(grip, 1.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)
	_step(grip, 400.0, _player(BOSS + Vector2(0.0, 300.0)))

	assert_eq(grip.get_direction(), Vector2.DOWN, "die Linie folgt der Figur")
	assert_almost_eq(grip.get_aim_progress(), 0.5, 0.0001)


func test_after_aiming_the_chain_always_holds_the_player() -> void:
	var grip := _bound_grip()

	assert_eq(grip.get_state(), DeathGripAbility.State.BOUND)
	assert_true(grip.is_busy())
	var constraint := grip.get_constraint()
	assert_eq(constraint.center, BOSS + Vector2(400.0, 0.0))
	assert_eq(constraint.radius, 24.0, "Radius der Figur plus Spielraum 6")
	assert_eq(grip.get_chains().size(), 1)
	assert_eq(grip.get_chains()[0].get_fraction(), 1.0)
	assert_eq(grip.get_chains()[0].anchor, BOSS, "die Kette hängt am Boss")


func test_the_chain_pulls_toward_the_boss_and_arriving_is_lethal() -> void:
	# Diesmal 500 weit weg: 422 bis zur Berührung, länger als 3 s × 110, also volles Tempo 110.
	var grip := _bound_grip(1.0, BOSS + Vector2(500.0, 0.0))
	var pulled := _player(BOSS + Vector2(500.0, 0.0))

	for step in 3:
		assert_eq(_step(grip, 1000.0, pulled), 10.0, "zwei Takte je Sekunde, %d" % step)
		pulled = _player(grip.get_bound_center())
	assert_almost_eq(grip.get_bound_center(), BOSS + Vector2(170.0, 0.0), Vector2(0.001, 0.001))

	assert_eq(_step(grip, 1000.0, pulled), INF, "die letzten 92 erreicht er in diesem Schritt")
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	assert_null(grip.get_constraint())


func test_a_player_already_at_the_boss_still_has_the_minimum_pull_time() -> void:
	# Gleich neben dem Boss (Abstand 78 = Berührung): tödlich erst nach den 3 s.
	var near := BOSS + Vector2(78.0, 0.0)
	var grip := _bound_grip(1.0, near)

	assert_eq(_step(grip, 2999.0, _player(near)), 25.0, "fünf Takte")
	assert_true(grip.is_player_bound())

	assert_eq(_step(grip, 1.0, _player(near)), INF)


func test_a_player_who_blinked_out_breaks_the_chain() -> void:
	var grip := _bound_grip()

	assert_eq(_step(grip, 16.0, _player(BOSS + Vector2(400.0, 250.0))), 0.0)

	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)
	assert_null(grip.get_constraint())


func test_the_link_is_a_target_in_the_middle_and_breaks_at_zero_life() -> void:
	var grip := _bound_grip()
	var targets := grip.get_targets()
	assert_eq(targets.size(), 1)
	assert_eq(targets[0].kind, CombatTarget.Kind.CHAIN)
	assert_eq(targets[0].hitbox.center, BOSS + Vector2(200.0, 0.0))
	assert_eq(targets[0].hitbox.radius, 26.0)

	grip.damage_chain(targets[0].target_id, 30.0)
	assert_almost_eq(grip.get_chains()[0].get_fraction(), 0.25, 0.0001)
	grip.damage_chain(targets[0].target_id + 1, 30.0)
	assert_true(grip.is_player_bound(), "eine andere Nummer trifft nicht")
	grip.damage_chain(targets[0].target_id, 10.0)

	assert_false(grip.is_player_bound())
	assert_eq(grip.get_targets(), [] as Array[CombatTarget])


func test_the_life_of_the_link_grows_with_the_tier_and_each_chain_has_its_own_number() -> void:
	var grip := _bound_grip(2.0)
	var first_id := grip.get_targets()[0].target_id
	grip.damage_chain(first_id, 60.0)
	assert_almost_eq(grip.get_chains()[0].get_fraction(), 0.25, 0.0001, "80 Leben")
	grip.damage_chain(first_id, 20.0)

	_step(grip, 14000.0, _player())
	_step(grip, 800.0, _player())

	assert_eq(grip.get_targets()[0].target_id, first_id + 1)
	assert_gt(first_id, 0, "die 0 ist der Boss")


func test_in_the_simulation_a_dodge_means_the_player_blinked_out_at_once() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())
	var filter := DodgingFilter.new()
	_step(grip, 3000.0, _player(), TWO, true, filter)

	_step(grip, 800.0, _player(), TWO, true, filter)

	assert_eq(filter.mechanics, [CombatMechanic.Kind.DEATH_GRIP] as Array[CombatMechanic.Kind])
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)


func test_a_due_grip_waits_while_another_ability_runs() -> void:
	var grip := DeathGripAbility.create(DeathGripConfig.new())

	_step(grip, 5000.0, _player(), TWO, false)
	assert_eq(grip.get_state(), DeathGripAbility.State.IDLE)

	_step(grip, 16.0, _player())
	assert_eq(grip.get_state(), DeathGripAbility.State.AIMING)


func test_the_hanging_chain_deals_damage_in_ticks_of_half_a_second() -> void:
	var grip := _bound_grip(1.0, BOSS + Vector2(500.0, 0.0))
	var player := _player(BOSS + Vector2(500.0, 0.0))

	assert_eq(_step(grip, 499.0, player), 0.0)
	assert_eq(_step(grip, 1.0, _player(grip.get_bound_center())), 5.0, "der erste Takt nach 0,5 s")
	assert_eq(_step(grip, 400.0, _player(grip.get_bound_center())), 0.0)
	assert_eq(_step(grip, 100.0, _player(grip.get_bound_center())), 5.0, "der zweite nach 1 s")


func test_a_freed_player_takes_no_more_chain_damage() -> void:
	var grip := _bound_grip(1.0, BOSS + Vector2(500.0, 0.0))
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(grip, 400.0, player)

	grip.damage_chain(grip.get_targets()[0].target_id, 40.0)

	assert_eq(_step(grip, 1000.0, player), 0.0)
