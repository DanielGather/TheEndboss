extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M7 des Inventars in PLAN.md,
# `updateMeleeAttack`, `advanceSpriteAnimation` und `startStrikeAnimation`. Der Gegner aus
# `EnemyFixture`: Kontaktschaden 8, Abklingzeit 800 ms, Angriffs-Clip 7 Bilder mit 10 fps (700 ms),
# Schaden bei Bild 4 (Index 3, ab 300 ms), Walk 8 Bilder mit 10 fps in einer Schleife.

var _enemy_def: MeleeEnemyDef


func before_each() -> void:
	_enemy_def = EnemyFixture.build_melee()


func _attack(walk_start_ms: float = 0.0) -> MeleeAttack:
	return MeleeAttack.create(_enemy_def, walk_start_ms)


func test_without_contact_nothing_happens() -> void:
	var attack := _attack()

	assert_eq(attack.advance(500.0, false), 0.0)
	assert_eq(attack.get_clip(), MeleeAttack.Clip.WALK)
	assert_false(attack.is_striking())


func test_contact_starts_a_strike_without_damage_yet() -> void:
	var attack := _attack()

	assert_eq(attack.advance(16.0, true), 0.0)
	assert_eq(attack.get_clip(), MeleeAttack.Clip.ATTACK)
	assert_true(attack.is_striking())


func test_the_damage_falls_when_the_hit_frame_is_reached() -> void:
	var attack := _attack()
	attack.advance(16.0, true)

	assert_eq(attack.advance(299.0, false), 0.0, "Bild 3 (Index 2)")
	assert_eq(attack.advance(1.0, false), 8.0, "Bild 4 (Index 3) bei 300 ms")


func test_the_damage_falls_only_once_per_strike() -> void:
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(300.0, false)

	assert_eq(attack.advance(100.0, false), 0.0)
	assert_eq(attack.advance(100.0, false), 0.0)


func test_the_hit_frame_comes_from_the_config() -> void:
	_enemy_def.sprite.attack_hit_frame = 2
	var attack := _attack()
	attack.advance(16.0, true)

	assert_eq(attack.advance(99.0, false), 0.0)
	assert_eq(attack.advance(1.0, false), 8.0)


func test_the_damage_comes_from_the_config() -> void:
	_enemy_def.contact_damage = 13.0
	var attack := _attack()
	attack.advance(16.0, true)

	assert_eq(attack.advance(300.0, false), 13.0)


func test_after_the_last_frame_the_enemy_walks_again() -> void:
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(699.0, false)
	assert_true(attack.is_striking(), "699 ms: noch im Schlag")

	attack.advance(1.0, false)

	assert_false(attack.is_striking())
	assert_eq(attack.get_clip(), MeleeAttack.Clip.WALK)


func test_a_new_strike_waits_for_the_contact_cooldown() -> void:
	var attack := _attack()
	attack.advance(16.0, true)

	assert_eq(attack.advance(799.0, true), 8.0, "Schaden des ersten Schlags, kein neuer Schlag")
	assert_false(attack.is_striking())
	attack.advance(1.0, true)
	assert_true(attack.is_striking(), "nach 800 ms der nächste Schlag")


func test_the_contact_cooldown_comes_from_the_config() -> void:
	_enemy_def.contact_damage_cooldown_ms = 1000.0
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(999.0, true)

	assert_false(attack.is_striking())
	attack.advance(1.0, true)
	assert_true(attack.is_striking())


func test_a_new_strike_starts_the_clip_from_the_beginning() -> void:
	_enemy_def.contact_damage_cooldown_ms = 100.0
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(200.0, false)

	attack.advance(100.0, true)

	assert_eq(attack.get_frame_index(false), 0, "neuer Schlag bei Bild 1")
	assert_eq(attack.advance(299.0, false), 0.0)
	assert_eq(attack.advance(1.0, false), 8.0)


func test_without_sync_the_damage_falls_at_once_on_contact() -> void:
	_enemy_def.sprite.sync_damage_to_hit_frame = false
	var attack := _attack()

	assert_eq(attack.advance(16.0, true), 8.0)
	assert_true(attack.is_striking(), "die Animation läuft trotzdem")
	assert_eq(attack.advance(400.0, false), 0.0, "kein zweiter Schaden beim Trefferbild")


func test_a_strike_blocks_movement_only_with_the_config_switch() -> void:
	var attack := _attack()
	attack.advance(16.0, true)
	assert_true(attack.blocks_movement())

	_enemy_def.sprite.stop_movement_while_attacking = false
	assert_false(attack.blocks_movement())


func test_walking_does_not_block_movement() -> void:
	assert_false(_attack().blocks_movement())


func test_the_frame_of_the_strike_follows_the_time() -> void:
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(450.0, false)

	assert_eq(attack.get_frame_index(true), 4)


func test_a_walking_enemy_loops_through_the_walk_clip() -> void:
	var attack := _attack()
	attack.advance(850.0, false)

	assert_eq(attack.get_frame_index(true), 0, "850 ms bei 10 fps: Bild 9 ist wieder Bild 1")
	attack.advance(130.0, false)
	assert_eq(attack.get_frame_index(true), 1)


func test_a_standing_enemy_shows_the_first_walk_frame() -> void:
	var attack := _attack()
	attack.advance(450.0, false)

	assert_eq(attack.get_frame_index(false), 0)


func test_the_walk_starts_at_the_given_time() -> void:
	assert_eq(_attack(350.0).get_frame_index(true), 3)


func test_the_strike_frame_uses_the_speed_of_the_attack_clip() -> void:
	# Angriff mit 20 fps: nach 300 ms Bild 7 (Index 6); Walk mit 10 fps stünde bei Index 3.
	_enemy_def.sprite.attack.fps = 20.0
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(300.0, false)

	assert_eq(attack.get_frame_index(true), 6)


func test_after_a_strike_the_walk_begins_at_its_first_frame() -> void:
	var attack := _attack()
	attack.advance(16.0, true)
	attack.advance(700.0, false)

	assert_eq(
		attack.get_frame_index(true), 0, "ohne Zurücksetzen stünde Walk bei 700 ms auf Bild 8"
	)
