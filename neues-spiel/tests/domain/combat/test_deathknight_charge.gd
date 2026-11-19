extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.2): der Sturmangriff. Werte der Config:
# erster Sturm nach 4 s, Pause 9 s, Warnung 1 s, Tempo 1100, höchstens 900 weit, Erholung 0,8 s,
# 35 Schaden. Arena 1800 × 1013, Boss-Radius 60, Rand 100 (Radius plus 40).

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const BOSS: Vector2 = Vector2(400.0, 500.0)
const RADIUS: float = 60.0
const MARGIN: float = 100.0


func _charge(min_phase: int = 1) -> DeathknightCharge:
	var config := DeathknightChargeConfig.new()
	config.min_phase = min_phase
	return DeathknightCharge.create(config)


func _player(center: Vector2) -> CircleHitbox:
	return CircleHitbox.create(center, 18.0)


func _step(
	charge: DeathknightCharge,
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase = BossPhase.Phase.ONE,
	may_start: bool = true,
	is_enraged: bool = false
) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return charge.advance(
		delta_ms, BOSS, RADIUS, MARGIN, player, ARENA_SIZE, phase, may_start, is_enraged, rng
	)


func test_the_first_charge_warns_after_four_seconds_toward_the_player() -> void:
	var charge := _charge()
	var player := _player(BOSS + Vector2(500.0, 0.0))

	_step(charge, 3999.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)

	_step(charge, 1.0, player)

	assert_eq(charge.get_state(), DeathknightCharge.State.WINDUP)
	assert_true(charge.is_busy())
	assert_eq(charge.get_origin(), BOSS)
	assert_almost_eq(charge.get_end(), BOSS + Vector2(900.0, 0.0), Vector2(0.0001, 0.0001))
	assert_eq(charge.get_windup_progress(), 0.0)


func test_the_stripe_ends_at_the_edge_of_the_arena() -> void:
	# Nach links: von x = 400 bis zum Rand bei x = 100 sind es nur 300.
	var charge := _charge()

	_step(charge, 4000.0, _player(BOSS + Vector2(-200.0, 0.0)))

	assert_almost_eq(charge.get_end(), Vector2(100.0, 500.0), Vector2(0.0001, 0.0001))


func test_the_dash_hits_a_player_on_the_stripe_once() -> void:
	var charge := _charge()
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(charge, 4000.0, player)
	_step(charge, 500.0, player)
	assert_almost_eq(charge.get_windup_progress(), 0.5, 0.0001)
	_step(charge, 500.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.DASHING)

	var damage := 0.0
	for step in 10:
		damage += _step(charge, 100.0, player)

	assert_eq(damage, 35.0, "einmal 35, obwohl er die Figur mehrere Schritte berührt")
	assert_eq(charge.get_state(), DeathknightCharge.State.RECOVERY, "900 / 1100 = 0,82 s")
	assert_almost_eq(charge.get_position(), BOSS + Vector2(900.0, 0.0), Vector2(0.0001, 0.0001))


func test_a_player_who_stepped_aside_is_not_hit() -> void:
	# Abstand zur Bahn 79, Radius des Bosses plus Figur 78.
	var charge := _charge()
	_step(charge, 4000.0, _player(BOSS + Vector2(500.0, 0.0)))
	_step(charge, 1000.0, _player(BOSS + Vector2(500.0, 0.0)))
	var aside := _player(BOSS + Vector2(500.0, 79.0))

	var damage := 0.0
	for step in 10:
		damage += _step(charge, 100.0, aside)

	assert_eq(damage, 0.0)


func test_a_fast_dash_still_hits_a_player_it_passes() -> void:
	# Ein Schritt von 1 s trägt ihn ganz durch die Figur hindurch; der Weg dazwischen zählt.
	var charge := _charge()
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(charge, 4000.0, player)
	_step(charge, 1000.0, player)

	assert_eq(_step(charge, 1000.0, player), 35.0)


func test_after_the_recovery_the_next_charge_waits_the_cooldown() -> void:
	var charge := _charge()
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(charge, 4000.0, player)
	_step(charge, 1000.0, player)
	_step(charge, 1000.0, player)
	_step(charge, 800.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)
	assert_false(charge.is_busy())

	_step(charge, 8999.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)
	_step(charge, 1.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.WINDUP)


func test_no_charge_before_its_phase() -> void:
	var charge := _charge(2)
	var player := _player(BOSS + Vector2(500.0, 0.0))

	_step(charge, 10000.0, player, BossPhase.Phase.ONE)
	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)

	_step(charge, 3999.0, player, BossPhase.Phase.TWO)
	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE, "4 s ab Phase 2")
	_step(charge, 1.0, player, BossPhase.Phase.TWO)
	assert_eq(charge.get_state(), DeathknightCharge.State.WINDUP)


func test_a_switched_off_charge_never_comes() -> void:
	var config := DeathknightChargeConfig.new()
	config.enabled = false
	var charge := DeathknightCharge.create(config)

	_step(charge, 60000.0, _player(BOSS + Vector2(500.0, 0.0)))

	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)


func test_a_due_charge_waits_while_another_ability_runs() -> void:
	var charge := _charge()
	var player := _player(BOSS + Vector2(500.0, 0.0))

	_step(charge, 6000.0, player, BossPhase.Phase.ONE, false)
	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)

	_step(charge, 16.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.WINDUP, "sofort, sobald er darf")


# Wut (Daniel 19.11.2026: „2, 3, 4 Mal hintereinander … und wird auch immer schneller“)


## Ein Sturm mit einer Serie fester Länge (für wiederholbare Rechnungen).
func _series_charge(count: int) -> DeathknightCharge:
	var config := DeathknightChargeConfig.new()
	config.enrage_min_count = count
	config.enrage_max_count = count
	return DeathknightCharge.create(config)


func test_in_the_rage_the_charges_come_in_a_series_and_get_faster() -> void:
	# Drei Stürme: Warnung 1 s, dann je 0,25 s Pause und 0,5 s Warnung; Tempo 1100, 1320, 1540.
	var charge := _series_charge(3)
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(charge, 4000.0, player, BossPhase.Phase.ONE, true, true)
	_step(charge, 1000.0, player)
	assert_eq(charge.get_speed(), 1100.0)
	_step(charge, 1000.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.RECOVERY)

	_step(charge, 250.0, player)

	assert_eq(charge.get_state(), DeathknightCharge.State.WINDUP, "der zweite zielt neu")
	assert_almost_eq(charge.get_origin(), BOSS + Vector2(900.0, 0.0), Vector2(0.0001, 0.0001))
	_step(charge, 500.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.DASHING)
	assert_almost_eq(charge.get_speed(), 1320.0, 0.0001)


func test_after_the_last_charge_of_the_series_the_pause_begins() -> void:
	var charge := _series_charge(2)
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(charge, 4000.0, player, BossPhase.Phase.ONE, true, true)
	_step(charge, 1000.0, player)
	_step(charge, 1000.0, player)
	_step(charge, 250.0, player)
	_step(charge, 500.0, player)
	_step(charge, 2000.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.RECOVERY)

	_step(charge, 799.0, player)
	assert_eq(charge.get_state(), DeathknightCharge.State.RECOVERY, "nach dem letzten 0,8 s")
	_step(charge, 1.0, player)

	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)


func test_without_rage_a_charge_comes_alone() -> void:
	var charge := _series_charge(3)
	var player := _player(BOSS + Vector2(500.0, 0.0))
	_step(charge, 4000.0, player)
	_step(charge, 1000.0, player)
	_step(charge, 1000.0, player)

	_step(charge, 800.0, player)

	assert_eq(charge.get_state(), DeathknightCharge.State.IDLE)
