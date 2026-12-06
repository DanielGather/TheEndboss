extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): der Ablauf eines Schritts aus `update`,
# `spawn`, `countAliveByDef`, `totalAliveCount`, `getTargetableEnemies`, `applyDamage`,
# `reapDeadInstances`, `resolveEnemyCollisions`, `updateArrows` und `updateCorpses`. Gegner aus
# `EnemyFixture`, Config aus `DungeonConfigFixture` (Welt 3000 x 1688).

var _config: DungeonConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _player(position: Vector2 = Vector2(1500.0, 800.0)) -> CircleHitbox:
	return CircleHitbox.create(position, 18.0)


func test_spawning_creates_the_archetype_of_the_config_with_rising_ids() -> void:
	var horde := EnemyHorde.new()
	var melee := horde.spawn(EnemyFixture.build_melee(), Vector2(10.0, 20.0), _rng)
	var ranged := horde.spawn(EnemyFixture.build_ranged(), Vector2.ZERO, _rng)
	var mage := horde.spawn(EnemyFixture.build_mage(), Vector2.ZERO, _rng)

	assert_true(melee is MeleeDungeonEnemy)
	assert_true(ranged is RangedDungeonEnemy)
	assert_true(mage is MageDungeonEnemy)
	assert_eq([melee.id, ranged.id, mage.id], [1, 2, 3])
	assert_eq(melee.position, Vector2(10.0, 20.0))
	assert_eq(horde.get_alive_count(), 3)


func test_the_walk_starts_at_a_random_time_within_the_walk_clip() -> void:
	# Walk 8 Bilder mit 10 fps: 800 ms; ein Wurf.
	var twin := RandomNumberGenerator.new()
	twin.seed = 5
	var expected_index := floori(twin.randf() * 800.0 / 100.0)
	var enemy := EnemyHorde.new().spawn(EnemyFixture.build_melee(), Vector2.ZERO, _rng)
	enemy.is_moving = true

	assert_eq(enemy.get_frame_index(), expected_index)
	assert_eq(_rng.state, twin.state, "genau ein Wurf")


func test_without_a_random_start_the_walk_begins_at_its_first_frame() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.sprite.randomize_walk_start = false
	var state_before := _rng.state
	var enemy := EnemyHorde.new().spawn(enemy_def, Vector2.ZERO, _rng)
	enemy.is_moving = true

	assert_eq(enemy.get_frame_index(), 0)
	assert_eq(_rng.state, state_before, "kein Wurf")


func test_the_alive_count_per_enemy_id() -> void:
	var horde := EnemyHorde.new()
	horde.spawn(EnemyFixture.build_melee("a"), Vector2.ZERO, _rng)
	horde.spawn(EnemyFixture.build_melee("a"), Vector2.ZERO, _rng)
	horde.spawn(EnemyFixture.build_melee("b"), Vector2.ZERO, _rng)

	assert_eq(horde.count_alive_of("a"), 2)
	assert_eq(horde.count_alive_of("b"), 1)
	assert_eq(horde.count_alive_of("c"), 0)


func test_targets_are_the_enemies_that_are_not_dying() -> void:
	var horde := EnemyHorde.new()
	var first := horde.spawn(EnemyFixture.build_melee(), Vector2(10.0, 20.0), _rng)
	var second := horde.spawn(EnemyFixture.build_melee(), Vector2(30.0, 40.0), _rng)
	horde.apply_damage(first.id, 100.0)

	var targets := horde.get_targets()

	assert_eq(targets.size(), 1)
	assert_eq(targets[0].id, str(second.id))
	assert_eq(targets[0].position, Vector2(30.0, 40.0))
	assert_eq(targets[0].radius, second.get_hitbox().radius)


func test_damage_reaches_the_enemy_with_that_id_once_it_is_dying_no_more() -> void:
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, _rng)

	assert_true(horde.apply_damage(enemy.id, 4.0).landed)
	assert_eq(enemy.hp, 6.0)
	assert_true(horde.apply_damage(enemy.id, 6.0).landed)
	assert_false(horde.apply_damage(enemy.id, 1.0).landed, "stirbt schon")
	assert_false(horde.apply_damage(999, 1.0).landed, "unbekannt")


func test_a_dying_enemy_is_removed_at_the_start_of_the_next_step_and_reported() -> void:
	var horde := EnemyHorde.new()
	var enemy_def := EnemyFixture.build_melee()
	var enemy := horde.spawn(enemy_def, Vector2(700.0, 500.0), _rng)
	horde.apply_damage(enemy.id, 10.0)
	assert_eq(horde.get_alive_count(), 1, "bis zum nächsten Schritt noch da")

	var step := horde.update(16.0, _player(), _config, _rng)

	assert_eq(horde.get_alive_count(), 0)
	assert_eq(step.deaths.size(), 1)
	assert_eq(step.deaths[0].position, Vector2(700.0, 500.0), "nicht mehr bewegt")
	assert_same(step.deaths[0].enemy_def, enemy_def)
	assert_eq(horde.get_corpses().size(), 1)


func test_a_dying_enemy_no_longer_attacks() -> void:
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(1500.0, 800.0), _rng)
	horde.update(16.0, _player(), _config, _rng)
	horde.apply_damage(enemy.id, 10.0)

	assert_eq(horde.update(300.0, _player(), _config, _rng).damage_to_player, 0.0)


func test_the_number_of_corpses_is_capped_and_the_oldest_goes_first() -> void:
	var horde := EnemyHorde.new()
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.sprite.max_corpses = 2
	for index in 3:
		var enemy := horde.spawn(enemy_def, Vector2(100.0 * index, 100.0), _rng)
		horde.apply_damage(enemy.id, 10.0)
		horde.update(16.0, _player(), _config, _rng)

	var corpses := horde.get_corpses()

	assert_eq(corpses.size(), 2)
	assert_eq(corpses[0].position, Vector2(100.0, 100.0))
	assert_eq(corpses[1].position, Vector2(200.0, 100.0))


func test_a_corpse_is_gone_when_it_has_faded_out() -> void:
	# Death-Clip 400 ms, liegen 600, ausblenden 300.
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(100.0, 100.0), _rng)
	horde.apply_damage(enemy.id, 10.0)
	horde.update(0.0, _player(), _config, _rng)
	horde.update(1299.0, _player(), _config, _rng)
	assert_eq(horde.get_corpses().size(), 1)

	horde.update(1.0, _player(), _config, _rng)

	assert_eq(horde.get_corpses().size(), 0)


func test_every_enemy_moves_toward_the_player() -> void:
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(500.0, 800.0), _rng)
	horde.update(1000.0, _player(), _config, _rng)

	assert_almost_eq(enemy.position.x, 600.0, 0.001)


func test_overlapping_enemies_are_pushed_apart_only_with_the_switch() -> void:
	var horde := EnemyHorde.new()
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.move_speed_px = 0.0001
	var first := horde.spawn(enemy_def, Vector2(500.0, 300.0), _rng)
	var second := horde.spawn(enemy_def, Vector2(510.0, 300.0), _rng)
	horde.update(16.0, _player(Vector2(500.0, 1500.0)), _config, _rng)
	assert_almost_eq(first.position.distance_to(second.position), 48.0, 0.01)

	_config.enemies_collide_with_each_other = false
	var still := EnemyHorde.new()
	var third := still.spawn(enemy_def, Vector2(500.0, 300.0), _rng)
	var fourth := still.spawn(enemy_def, Vector2(510.0, 300.0), _rng)
	still.update(16.0, _player(Vector2(500.0, 1500.0)), _config, _rng)
	assert_almost_eq(third.position.distance_to(fourth.position), 10.0, 0.01)


func test_a_channeling_mage_stays_put_when_others_push() -> void:
	var horde := EnemyHorde.new()
	var mage := horde.spawn(EnemyFixture.build_mage(), Vector2(500.0, 300.0), _rng)
	mage.has_entered_world = true
	horde.update(1500.0, _player(Vector2(1200.0, 300.0)), _config, _rng)
	assert_true(mage.is_fixed())
	var melee_def := EnemyFixture.build_melee()
	melee_def.move_speed_px = 0.0001
	var melee := horde.spawn(melee_def, Vector2(510.0, 300.0), _rng)

	horde.update(16.0, _player(Vector2(1200.0, 300.0)), _config, _rng)

	assert_eq(mage.position, Vector2(500.0, 300.0))
	assert_gt(melee.position.x, 535.0, "der andere nimmt die ganze Überlappung")


func test_pushing_cannot_move_an_enemy_out_of_the_world_once_inside() -> void:
	var horde := EnemyHorde.new()
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.move_speed_px = 0.0001
	var first := horde.spawn(enemy_def, Vector2(30.0, 300.0), _rng)
	horde.spawn(enemy_def, Vector2(40.0, 300.0), _rng)
	horde.update(16.0, _player(Vector2(30.0, 1500.0)), _config, _rng)

	assert_gte(first.position.x, 24.0)


func test_the_damage_of_all_attacks_adds_up() -> void:
	var horde := EnemyHorde.new()
	horde.spawn(EnemyFixture.build_melee(), Vector2(1480.0, 800.0), _rng)
	horde.spawn(EnemyFixture.build_melee(), Vector2(1520.0, 800.0), _rng)
	horde.update(16.0, _player(), _config, _rng)

	assert_eq(horde.update(300.0, _player(), _config, _rng).damage_to_player, 16.0)


func test_damage_reaches_only_the_enemy_with_that_id() -> void:
	var horde := EnemyHorde.new()
	var first := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, _rng)
	var second := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, _rng)

	horde.apply_damage(second.id, 3.0)

	assert_eq(first.hp, 10.0)
	assert_eq(second.hp, 7.0)


func test_with_a_corpse_limit_of_zero_no_corpse_is_left() -> void:
	var horde := EnemyHorde.new()
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.sprite.max_corpses = 0
	var enemy := horde.spawn(enemy_def, Vector2.ZERO, _rng)
	horde.apply_damage(enemy.id, 10.0)

	horde.update(16.0, _player(), _config, _rng)

	assert_eq(horde.get_corpses().size(), 0)
