extends GutTest

# Neu, ohne Vorbild in TheIdle (Sprite von Daniel 19.11.2026): Welchen Clip der Deathknight zeigt.
# Tod vor allem, dann die laufende Fähigkeit, sonst Laufen oder Stehen; er schaut zur Figur, im
# Sturm in Sturmrichtung. Werte: Sturm nach 4 s mit 1 s Warnung; der Boss läuft sonst nicht (Tempo
# 0,0001), außer im Test des Laufens; ohne Schild.

const START: Vector2 = Vector2(900.0, 506.5)


func _boss(speed: float = 0.0001) -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.movement.speed = speed
	config.charge = DeathknightChargeConfig.new()
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	return DeathknightState.create(config, START)


func _step(boss: DeathknightState, delta_ms: float, player: CircleHitbox) -> void:
	boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE, DeathknightFixture.rng())


func test_a_standing_boss_idles_and_a_walking_one_walks() -> void:
	var player := CircleHitbox.create(START + Vector2(500.0, 0.0), 18.0)
	var standing := _boss()
	_step(standing, 100.0, player)
	assert_eq(DeathknightAnimation.choose(standing, 1.0), DeathknightAnimation.State.IDLE)

	var walking := _boss(150.0)
	_step(walking, 500.0, player)

	assert_eq(DeathknightAnimation.choose(walking, 1.0), DeathknightAnimation.State.WALK)


func test_the_charge_shows_windup_dash_and_recovery() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(-500.0, 0.0), 18.0)
	_step(boss, 4000.0, player)
	assert_eq(DeathknightAnimation.choose(boss, 1.0), DeathknightAnimation.State.CHARGE_WINDUP)
	assert_false(DeathknightAnimation.is_facing_right(boss, player.center), "Sturm nach links")

	_step(boss, 1000.0, player)
	assert_eq(DeathknightAnimation.choose(boss, 1.0), DeathknightAnimation.State.CHARGE_DASH)

	_step(boss, 1000.0, player)
	assert_eq(DeathknightAnimation.choose(boss, 1.0), DeathknightAnimation.State.CHARGE_RECOVERY)


func test_a_defeated_boss_shows_his_death() -> void:
	var boss := _boss()
	boss.take_damage(1000.0)

	assert_eq(DeathknightAnimation.choose(boss, 1.0), DeathknightAnimation.State.DEATH)


func test_without_an_ability_he_faces_the_player() -> void:
	var boss := _boss()

	assert_true(DeathknightAnimation.is_facing_right(boss, START + Vector2(10.0, 0.0)))
	assert_false(DeathknightAnimation.is_facing_right(boss, START + Vector2(-10.0, 0.0)))


func test_every_state_has_a_clip_of_the_look() -> void:
	var clips := (load("res://src/config/deathknight_look.tres") as DeathknightLook).get_clips()

	for state: DeathknightAnimation.State in DeathknightAnimation.State.values():
		assert_true(clips.has(DeathknightAnimation.get_clip_name(state)), str(state))
