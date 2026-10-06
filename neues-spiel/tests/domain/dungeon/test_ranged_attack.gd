extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M8 des Inventars in PLAN.md,
# `updateRangedAttack`, `startShotAnimation`, `advanceArcherAnimation` und der Pfeil aus
# `spawnArrow`. Der Schütze aus `EnemyFixture`: Abklingzeit 3000 ms, Pfeil 6 Schaden, 280 Einheiten
# pro Sekunde; Angriffs-Clip 9 Bilder mit 10 fps (900 ms), Pfeil bei Bild 7 (Index 6, ab 600 ms);
# Pfeil-Hitbox 4 mal Pfeil-Skalierung 3 = 12.

const MUZZLE: Vector2 = Vector2(100.0, 100.0)
const PLAYER: Vector2 = Vector2(400.0, 500.0)

var _enemy_def: RangedEnemyDef


func before_each() -> void:
	_enemy_def = EnemyFixture.build_ranged()


func _attack(walk_start_ms: float = 0.0) -> RangedAttack:
	return RangedAttack.create(_enemy_def, walk_start_ms)


## Bis zum Start des ersten Schusses (die volle Abklingzeit nach dem Spawn).
func _until_first_shot(attack: RangedAttack) -> void:
	attack.advance(3000.0, MUZZLE, PLAYER)


func test_a_fresh_enemy_waits_its_full_cooldown_before_the_first_shot() -> void:
	var attack := _attack()

	assert_null(attack.advance(2999.0, MUZZLE, PLAYER))
	assert_false(attack.is_shooting())
	assert_null(attack.advance(1.0, MUZZLE, PLAYER))
	assert_true(attack.is_shooting(), "nach 3000 ms beginnt der Schuss")


func test_the_arrow_comes_out_at_the_release_frame() -> void:
	var attack := _attack()
	_until_first_shot(attack)

	assert_null(attack.advance(599.0, MUZZLE, PLAYER))
	var arrow := attack.advance(1.0, MUZZLE, PLAYER)

	assert_not_null(arrow, "Bild 7 bei 600 ms")
	assert_eq(arrow.position, MUZZLE)
	assert_almost_eq(arrow.velocity.x, 168.0, 0.001)
	assert_almost_eq(arrow.velocity.y, 224.0, 0.001)
	assert_eq(arrow.damage, 6.0)
	assert_eq(arrow.hit_radius, 12.0)
	assert_same(arrow.sprite, _enemy_def.sprite, "das Bild des Schützen")


func test_only_one_arrow_per_shot() -> void:
	var attack := _attack()
	_until_first_shot(attack)
	attack.advance(600.0, MUZZLE, PLAYER)

	assert_null(attack.advance(100.0, MUZZLE, PLAYER))
	assert_null(attack.advance(100.0, MUZZLE, PLAYER))


func test_the_release_frame_and_the_arrow_values_come_from_the_config() -> void:
	_enemy_def.sprite.release_frame = 3
	_enemy_def.arrow_damage = 9.0
	_enemy_def.arrow_speed_px = 100.0
	_enemy_def.sprite.arrow_hitbox_radius_px = 5.0
	_enemy_def.sprite.arrow_scale = 2.0
	var attack := _attack()
	_until_first_shot(attack)

	assert_null(attack.advance(199.0, MUZZLE, PLAYER))
	var arrow := attack.advance(1.0, MUZZLE, PLAYER)

	assert_not_null(arrow)
	assert_eq(arrow.damage, 9.0)
	assert_almost_eq(arrow.velocity.length(), 100.0, 0.001)
	assert_eq(arrow.hit_radius, 10.0)


func test_aiming_at_the_release_takes_the_positions_at_the_release() -> void:
	var attack := _attack()
	_until_first_shot(attack)
	attack.advance(300.0, MUZZLE, PLAYER)

	var arrow := attack.advance(300.0, Vector2(0.0, 0.0), Vector2(0.0, 50.0))

	assert_eq(arrow.position, Vector2.ZERO)
	assert_almost_eq(arrow.velocity.x, 0.0, 0.001)
	assert_almost_eq(arrow.velocity.y, 280.0, 0.001)


func test_aiming_at_the_start_keeps_the_direction_of_the_start() -> void:
	_enemy_def.sprite.aim_at = RangedSpriteDef.AimTime.START
	var attack := _attack()
	_until_first_shot(attack)

	var arrow := attack.advance(600.0, Vector2(0.0, 0.0), Vector2(0.0, 50.0))

	assert_eq(arrow.position, Vector2.ZERO, "der Pfeil startet an der Mündung beim Abschuss")
	assert_almost_eq(arrow.velocity.x, 168.0, 0.001)
	assert_almost_eq(arrow.velocity.y, 224.0, 0.001)


func test_without_sync_the_arrow_comes_out_at_the_start_of_the_shot() -> void:
	_enemy_def.sprite.sync_arrow_to_release_frame = false
	var attack := _attack()
	attack.advance(2999.0, MUZZLE, PLAYER)

	assert_not_null(attack.advance(1.0, MUZZLE, PLAYER))
	assert_true(attack.is_shooting(), "die Animation läuft trotzdem")
	assert_null(attack.advance(600.0, MUZZLE, PLAYER), "kein zweiter Pfeil beim Freigabebild")


func test_the_next_shot_comes_after_the_cooldown() -> void:
	var attack := _attack()
	_until_first_shot(attack)
	attack.advance(2999.0, MUZZLE, PLAYER)
	assert_false(attack.is_shooting())

	attack.advance(1.0, MUZZLE, PLAYER)

	assert_true(attack.is_shooting())


func test_a_short_cooldown_waits_for_the_running_shot_animation() -> void:
	_enemy_def.attack_cooldown_ms = 500.0
	var attack := _attack()
	attack.advance(500.0, MUZZLE, PLAYER)
	attack.advance(899.0, MUZZLE, PLAYER)
	assert_eq(attack.get_frame_index(true), 8, "noch im ersten Schuss, Bild 9")

	# Erst endet der Clip, dann startet im selben Schritt der nächste Schuss (die Abklingzeit war
	# schon abgelaufen), wie in `updateRangedAttack`.
	attack.advance(1.0, MUZZLE, PLAYER)
	assert_true(attack.is_shooting())
	assert_eq(attack.get_frame_index(true), 0, "der neue Schuss beginnt bei Bild 1")


func test_shooting_blocks_movement_only_with_the_config_switch() -> void:
	var attack := _attack()
	assert_false(attack.blocks_movement())
	_until_first_shot(attack)
	assert_true(attack.blocks_movement())

	_enemy_def.sprite.stop_movement_while_attacking = false
	assert_false(attack.blocks_movement())


func test_the_shot_frame_uses_the_speed_of_the_attack_clip() -> void:
	_enemy_def.sprite.attack.fps = 20.0
	var attack := _attack()
	_until_first_shot(attack)
	attack.advance(300.0, MUZZLE, PLAYER)

	assert_eq(attack.get_frame_index(true), 6)


func test_after_the_shot_the_walk_begins_at_its_first_frame() -> void:
	var attack := _attack()
	_until_first_shot(attack)
	attack.advance(900.0, MUZZLE, PLAYER)

	assert_false(attack.is_shooting())
	assert_eq(attack.get_frame_index(true), 0)


func test_the_walk_starts_at_the_given_time_and_loops() -> void:
	var attack := _attack(350.0)

	assert_eq(attack.get_frame_index(true), 3)
	attack.advance(500.0, MUZZLE, PLAYER)
	assert_eq(attack.get_frame_index(true), 0, "850 ms: Bild 9 ist wieder Bild 1")


func test_a_standing_archer_shows_the_first_walk_frame() -> void:
	var attack := _attack(350.0)

	assert_eq(attack.get_frame_index(false), 0)
