extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M12 des Inventars in PLAN.md,
# `spawnCorpse` und `updateCorpses`. Nahkämpfer aus `EnemyFixture`: Death-Clip 4 Bilder mit 10 fps
# (400 ms), dann `corpse_linger_ms` 600 liegen, dann `corpse_fade_out_ms` 300 ausblenden: Ende bei
# 1300 ms.


func _corpse() -> EnemyCorpse:
	var enemy := MeleeDungeonEnemy.create(4, EnemyFixture.build_melee(), Vector2(10.0, 20.0), 0.0)
	enemy.facing = PlayerMovement.Facing.LEFT
	return EnemyCorpse.create(9, enemy)


func test_the_corpse_keeps_place_facing_and_sprite_of_the_enemy() -> void:
	var corpse := _corpse()

	assert_eq(corpse.id, 9)
	assert_eq(corpse.position, Vector2(10.0, 20.0))
	assert_eq(corpse.facing, PlayerMovement.Facing.LEFT)
	assert_not_null(corpse.sprite)


func test_the_death_clip_plays_once_and_stays_on_its_last_frame() -> void:
	var corpse := _corpse()
	assert_eq(corpse.get_frame_index(), 0)
	corpse.advance(250.0)
	assert_eq(corpse.get_frame_index(), 2)
	corpse.advance(1000.0)
	assert_eq(corpse.get_frame_index(), 3)


func test_the_corpse_is_opaque_until_the_linger_time_is_over() -> void:
	var corpse := _corpse()
	corpse.advance(1000.0)

	assert_eq(corpse.get_alpha(), 1.0)


func test_then_it_fades_out_linearly() -> void:
	var corpse := _corpse()
	corpse.advance(1150.0)

	assert_almost_eq(corpse.get_alpha(), 0.5, 0.0001)
	assert_false(corpse.is_finished())


func test_it_is_gone_when_the_fade_is_over() -> void:
	var corpse := _corpse()
	corpse.advance(1299.0)
	assert_false(corpse.is_finished())

	corpse.advance(1.0)

	assert_true(corpse.is_finished())


func test_linger_and_fade_come_from_the_sprite_config() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.sprite.corpse_linger_ms = 100
	enemy_def.sprite.corpse_fade_out_ms = 200
	var enemy := MeleeDungeonEnemy.create(1, enemy_def, Vector2.ZERO, 0.0)
	var corpse := EnemyCorpse.create(1, enemy)
	corpse.advance(600.0)

	assert_almost_eq(corpse.get_alpha(), 0.5, 0.0001)
	corpse.advance(100.0)
	assert_true(corpse.is_finished())
