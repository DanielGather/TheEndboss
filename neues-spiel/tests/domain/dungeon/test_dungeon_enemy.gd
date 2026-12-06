extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M11 des Inventars in PLAN.md
# (`applyDamage`, `getTargetableEnemies`) und das Zusammenspiel von Bewegung, Blickrichtung und
# Angriff je Archetyp aus `updateMovement`, `updateAnimatedState` und `updateAttack`. Die Gegner aus
# `EnemyFixture` (Leben 10, Tempo 100); Welt 3000 x 1688, Hysterese 15.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const HYSTERESIS: float = 15.0


func _melee(position: Vector2) -> MeleeDungeonEnemy:
	return MeleeDungeonEnemy.create(1, EnemyFixture.build_melee(), position, 0.0)


func _ranged(position: Vector2) -> RangedDungeonEnemy:
	return RangedDungeonEnemy.create(2, EnemyFixture.build_ranged(), position, 0.0)


func _mage(position: Vector2) -> MageDungeonEnemy:
	return MageDungeonEnemy.create(3, EnemyFixture.build_mage(), position, 0.0)


func _player(position: Vector2) -> CircleHitbox:
	return CircleHitbox.create(position, 18.0)


func test_a_new_enemy_has_its_id_position_and_full_life() -> void:
	var enemy := _melee(Vector2(100.0, 200.0))

	assert_eq(enemy.id, 1)
	assert_eq(enemy.position, Vector2(100.0, 200.0))
	assert_eq(enemy.hp, 10.0)
	assert_false(enemy.is_dying())


func test_damage_lowers_the_life_and_at_zero_the_enemy_is_dying() -> void:
	var enemy := _melee(Vector2.ZERO)

	assert_true(enemy.take_damage(4.0).landed)
	assert_eq(enemy.hp, 6.0)
	assert_false(enemy.is_dying())
	assert_true(enemy.take_damage(6.0).landed)
	assert_true(enemy.is_dying(), "bei 0 Leben")


func test_a_dying_enemy_takes_no_more_damage() -> void:
	var enemy := _melee(Vector2.ZERO)
	enemy.take_damage(15.0)

	assert_false(enemy.take_damage(3.0).landed)
	assert_eq(enemy.hp, -5.0)


func test_the_hitbox_comes_from_the_sprite() -> void:
	var enemy := _melee(Vector2(50.0, 60.0))
	var sprite := enemy.get_def().get_sprite()

	assert_eq(enemy.get_hitbox().center, Vector2(50.0, 60.0))
	assert_eq(enemy.get_hitbox().radius, sprite.hitbox_radius_px * sprite.scale)
	assert_eq(enemy.get_hitbox_radius(), sprite.hitbox_radius_px * sprite.scale, "ohne Objekt")


func test_a_melee_enemy_chases_the_player_and_counts_as_moving() -> void:
	var enemy := _melee(Vector2(500.0, 500.0))
	enemy.move(1000.0, Vector2(1000.0, 500.0), WORLD, HYSTERESIS)

	assert_almost_eq(enemy.position.x, 600.0, 0.001)
	assert_true(enemy.is_moving)


func test_a_striking_melee_enemy_stands() -> void:
	var enemy := _melee(Vector2(500.0, 500.0))
	enemy.attack(16.0, _player(Vector2(510.0, 500.0)))
	enemy.move(500.0, Vector2(1000.0, 500.0), WORLD, HYSTERESIS)

	assert_eq(enemy.position, Vector2(500.0, 500.0))
	assert_false(enemy.is_moving)


func test_a_melee_enemy_hits_a_touching_player_at_the_hit_frame() -> void:
	# Hitbox 8 mal 3 = 24, Figur 18: Berührung bis Abstand 42.
	var enemy := _melee(Vector2(500.0, 500.0))
	assert_eq(enemy.attack(16.0, _player(Vector2(542.0, 500.0))).damage, 0.0)

	assert_eq(enemy.attack(300.0, _player(Vector2(900.0, 500.0))).damage, 8.0)


func test_a_melee_enemy_does_not_strike_a_player_out_of_reach() -> void:
	var enemy := _melee(Vector2(500.0, 500.0))
	enemy.attack(16.0, _player(Vector2(542.1, 500.0)))

	assert_false(enemy.get_melee_attack().is_striking())


func test_the_enemy_looks_toward_the_player_beyond_the_deadzone() -> void:
	var enemy := _melee(Vector2(500.0, 500.0))
	enemy.move(16.0, Vector2(400.0, 500.0), WORLD, HYSTERESIS)
	assert_eq(enemy.facing, PlayerMovement.Facing.LEFT)

	var still := _ranged(Vector2(500.0, 500.0))
	still.has_entered_world = true
	still.facing = PlayerMovement.Facing.LEFT
	still.move(16.0, Vector2(500.0 + 4.0, 500.0 + 850.0), WORLD, HYSTERESIS)
	assert_eq(still.facing, PlayerMovement.Facing.LEFT, "4 Einheiten: in der Totzone")


func test_an_enemy_is_held_in_the_world_once_it_was_inside() -> void:
	var enemy := _melee(Vector2(-200.0, 500.0))
	enemy.move(16.0, Vector2(-1000.0, 500.0), WORLD, HYSTERESIS)
	assert_lt(enemy.position.x, 0.0, "draußen, nie drin gewesen: frei")

	# Geprüft wird nach dem Schritt (wie `containWithinArena`): erst ein kleiner Schritt innen.
	var inside := _melee(Vector2(30.0, 500.0))
	inside.move(16.0, Vector2(-1000.0, 500.0), WORLD, HYSTERESIS)
	inside.move(1000.0, Vector2(-1000.0, 500.0), WORLD, HYSTERESIS)
	assert_eq(inside.position.x, 24.0, "war drin: am Rand gehalten")
	assert_true(inside.has_entered_world)


func test_a_ranged_enemy_keeps_its_distance() -> void:
	var enemy := _ranged(Vector2(500.0, 500.0))
	enemy.has_entered_world = true
	enemy.move(1000.0, Vector2(800.0, 500.0), WORLD, HYSTERESIS)

	assert_almost_eq(enemy.position.x, 400.0, 0.001, "zu nah: zurück")


func test_a_ranged_enemy_outside_the_world_walks_in_even_when_close() -> void:
	var enemy := _ranged(Vector2(-80.0, 500.0))
	enemy.move(1000.0, Vector2(200.0, 500.0), WORLD, HYSTERESIS)

	assert_almost_eq(enemy.position.x, 20.0, 0.001)


func test_a_shooting_ranged_enemy_stands_and_its_arrow_comes_from_the_muzzle() -> void:
	var enemy := _ranged(Vector2(500.0, 500.0))
	enemy.has_entered_world = true
	enemy.attack(3000.0, _player(Vector2(2000.0, 500.0)))
	enemy.move(500.0, Vector2(2000.0, 500.0), WORLD, HYSTERESIS)
	assert_eq(enemy.position, Vector2(500.0, 500.0))

	var arrow := enemy.attack(600.0, _player(Vector2(2000.0, 500.0))).arrow

	assert_not_null(arrow)
	var sprite := enemy.get_def().get_sprite() as RangedSpriteDef
	assert_eq(arrow.position, EnemyBody.get_muzzle(enemy.position, enemy.facing, sprite))


func test_a_channeling_mage_neither_moves_nor_turns_and_is_fixed() -> void:
	var enemy := _mage(Vector2(500.0, 500.0))
	enemy.has_entered_world = true
	assert_false(enemy.is_fixed())
	enemy.attack(1500.0, _player(Vector2(2000.0, 500.0)))
	assert_true(enemy.is_fixed())

	enemy.move(500.0, Vector2(-2000.0, 500.0), WORLD, HYSTERESIS)

	assert_eq(enemy.position, Vector2(500.0, 500.0))
	assert_eq(enemy.facing, PlayerMovement.Facing.RIGHT, "fest zur Strahlseite")


func test_a_mage_keeps_its_distance_when_it_is_not_channeling() -> void:
	var enemy := _mage(Vector2(500.0, 500.0))
	enemy.has_entered_world = true
	enemy.move(1000.0, Vector2(2000.0, 500.0), WORLD, HYSTERESIS)

	assert_almost_eq(enemy.position.x, 600.0, 0.001, "1500 > 715: vor")


func test_a_mage_beam_damages_the_player() -> void:
	var enemy := _mage(Vector2(500.0, 500.0))
	enemy.attack(1500.0, _player(Vector2(800.0, 500.0)))
	enemy.attack(500.0, _player(Vector2(800.0, 500.0)))

	assert_eq(enemy.attack(16.0, _player(Vector2(800.0, 500.0))).damage, 4.0)


func test_melee_and_ranged_enemies_are_never_fixed() -> void:
	assert_false(_melee(Vector2.ZERO).is_fixed())
	assert_false(_ranged(Vector2.ZERO).is_fixed())


func test_the_reward_and_the_drops_come_from_the_config() -> void:
	var enemy := _mage(Vector2.ZERO)

	assert_eq(enemy.get_def().xp_reward, 12)
	assert_eq(enemy.get_def().drops.size(), 1)


func test_the_mage_turns_to_the_beam_side_when_the_telegraph_begins() -> void:
	var enemy := _mage(Vector2(500.0, 500.0))

	enemy.attack(1500.0, _player(Vector2(100.0, 500.0)))

	assert_eq(enemy.facing, PlayerMovement.Facing.LEFT, "ohne Bewegung, nur durch den Angriff")
