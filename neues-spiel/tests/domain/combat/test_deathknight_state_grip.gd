extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.3, neu nach Daniels Probelauf 19.11.2026):
# der Todesgriff im Zustand des Deathknight. Er kommt erst in Phase 2, der Boss steht dabei, die
# Kette ist die Bewegungsgrenze der Figur, ihr Glied ein Ziel neben dem Boss, und Griff und Sturm
# laufen nie zugleich. Ohne Schild (also ohne Flächenzauber); der Boss läuft sonst nicht (Tempo
# 0,0001). Werte: Griff 3 s nach Phase 2, Zielen 0,8 s, Zug 110 je Sekunde, Glied 40 Leben; Sturm
# 4 s nach Kampfbeginn.

const START: Vector2 = Vector2(900.0, 506.5)
const BOSS_ID: int = 0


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
	return boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE, DeathknightFixture.rng())


func test_the_chain_holds_the_player_and_its_link_is_a_target() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	_step(boss, 3000.0, player)
	assert_eq(boss.get_death_grip().get_state(), DeathGripAbility.State.AIMING)
	assert_null(boss.get_player_constraint())
	assert_eq(boss.get_targets(BOSS_ID).size(), 1)

	_step(boss, 800.0, player)

	assert_eq(boss.get_player_constraint().center, player.center)
	var targets := boss.get_targets(BOSS_ID)
	assert_eq(targets.size(), 2)
	assert_eq(targets[1].kind, CombatTarget.Kind.CHAIN)
	assert_eq(boss.get_position(), START, "im Griff steht er")


func test_shooting_the_link_frees_the_player_and_spares_the_boss() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	_step(boss, 3000.0, player)
	_step(boss, 800.0, player)
	_step(boss, 16.0, player)
	var link := boss.get_targets(BOSS_ID)[1]

	boss.take_damage_on(link.target_id, 40.0, BOSS_ID)

	assert_null(boss.get_player_constraint())
	assert_eq(boss.get_hp(), 70.0, "der Schaden am Glied trifft nicht den Boss")


func test_a_player_pulled_to_the_boss_dies() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	_step(boss, 3000.0, player)
	_step(boss, 800.0, player)

	var damage := 0.0
	for step in 40:
		var constraint := boss.get_player_constraint()
		if constraint == null:
			break
		damage = _step(boss, 100.0, CircleHitbox.create(constraint.center, 18.0))

	assert_eq(damage, INF, "322 bis zur Berührung, gut 2,9 s")


func test_the_charge_waits_until_the_grip_is_over() -> void:
	# Griff ab 3 s; der Sturm wäre bei 4 s fällig. Die Figur zerschießt das Glied bei 5 s.
	var boss := _boss(true)
	var player := CircleHitbox.create(START + Vector2(400.0, 0.0), 18.0)
	for step in 50:
		var constraint := boss.get_player_constraint()
		if constraint != null:
			player = CircleHitbox.create(constraint.center, 18.0)
		_step(boss, 100.0, player)
	assert_true(boss.get_death_grip().is_busy())
	assert_eq(boss.get_charge().get_state(), DeathknightCharge.State.IDLE)

	boss.take_damage_on(boss.get_targets(BOSS_ID)[1].target_id, 40.0, BOSS_ID)
	_step(boss, 100.0, player)

	assert_false(boss.get_death_grip().is_busy())
	assert_eq(boss.get_charge().get_state(), DeathknightCharge.State.WINDUP, "danach sofort")
