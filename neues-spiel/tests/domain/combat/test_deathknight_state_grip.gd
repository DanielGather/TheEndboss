extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.3): der Todesgriff im Zustand des
# Deathknight. Er kommt erst in Phase 2, der Boss steht dabei, die Fessel ist die Bewegungsgrenze
# der Figur, und Griff und Sturm laufen nie zugleich. Ohne Schild (also ohne Flächenzauber); der
# Boss läuft sonst nicht (Tempo 0,0001). Werte: Griff 3 s nach Phase 2, Zielen 0,8 s, Kette 900/s,
# Fessel 2 s; Sturm 4 s nach Kampfbeginn.

const START: Vector2 = Vector2(900.0, 506.5)


func _boss(with_charge: bool = false) -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.death_grip = DeathGripConfig.new()
	config.charge = DeathknightChargeConfig.new()
	config.charge.enabled = with_charge
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	var boss := DeathknightState.create(config, START)
	boss.take_damage(30.0)
	return boss


func _step(boss: DeathknightState, delta_ms: float, player: CircleHitbox) -> float:
	return boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE)


func test_the_bound_player_is_held_by_the_constraint_of_the_boss() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	_step(boss, 3000.0, player)
	assert_eq(boss.get_death_grip().get_state(), DeathGripAbility.State.AIMING)
	assert_null(boss.get_player_constraint())

	_step(boss, 800.0, player)
	var damage := _step(boss, 500.0, player)

	assert_eq(damage, 10.0)
	assert_eq(boss.get_player_constraint().center, player.center)
	assert_eq(boss.get_position(), START, "im Griff steht er")


func test_the_charge_waits_until_the_grip_is_over() -> void:
	# Griff ab 3 s (Zielen, 0,41 s Flug, 2 s Fessel bis 6,3 s); der Sturm wäre bei 4 s fällig.
	var boss := _boss(true)
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	for step in 50:
		_step(boss, 100.0, player)
	assert_true(boss.get_death_grip().is_busy())
	assert_eq(boss.get_charge().get_state(), DeathknightCharge.State.IDLE)

	for step in 20:
		_step(boss, 100.0, player)

	assert_false(boss.get_death_grip().is_busy())
	assert_ne(boss.get_charge().get_state(), DeathknightCharge.State.IDLE, "danach sofort")
