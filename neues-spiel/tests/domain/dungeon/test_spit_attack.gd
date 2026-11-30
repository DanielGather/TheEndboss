extends GutTest

# Seuchen-Ghul (Wunsch von Daniel vom 29.11.2026): Ein Spucker hält Abstand wie der Schütze, beginnt
# mit der vollen Abklingzeit, spuckt nur in Reichweite, steht während des Spuckens still und lässt
# den Schleimklumpen beim Spuckbild (Bild 5) aus dem Maul fliegen, gezielt auf die Stelle, an der
# die Figur in diesem Moment steht. Test-Sprite: 10 Bilder pro Sekunde, Bild 5 beginnt nach 400 ms,
# Maul (28, -41) bei Maßstab 2.

const STEP_MS: float = 50.0

var _def: SpitterEnemyDef


func before_each() -> void:
	_def = EnemyFixture.build_spitter()


func _hitbox(center: Vector2) -> CircleHitbox:
	return CircleHitbox.create(center, 10.0)


## Spielt Angriffe, bis ein Klumpen entsteht (höchstens `max_ms`); null, wenn keiner kommt.
func _attack_until_glob(enemy: SpitterDungeonEnemy, player: Vector2, max_ms: float) -> SlimeGlob:
	var elapsed := 0.0
	while elapsed < max_ms:
		var result := enemy.attack(STEP_MS, _hitbox(player))
		elapsed += STEP_MS
		if result.glob != null:
			return result.glob
	return null


func test_it_waits_one_cooldown_then_spits_from_its_mouth_at_the_player() -> void:
	var enemy := _def.spawn_enemy(1, Vector2.ZERO, 0.0) as SpitterDungeonEnemy
	var player := Vector2(300.0, 0.0)

	assert_null(_attack_until_glob(enemy, player, 3400.0), "Schonfrist")
	var glob := _attack_until_glob(enemy, player, 1000.0)

	assert_not_null(glob)
	assert_eq(glob.start, Vector2(56.0, -82.0), "Maul mal Maßstab 2")
	assert_eq(glob.target, player)
	assert_eq(glob.damage, 15.0)


func test_the_mouth_is_mirrored_when_it_looks_left() -> void:
	var enemy := _def.spawn_enemy(1, Vector2.ZERO, 0.0) as SpitterDungeonEnemy
	enemy.facing = PlayerMovement.Facing.LEFT

	assert_eq(enemy.get_mouth(), Vector2(-56.0, -82.0))


func test_it_aims_where_the_player_stands_at_the_spit_frame() -> void:
	var enemy := _def.spawn_enemy(1, Vector2.ZERO, 0.0) as SpitterDungeonEnemy
	var elapsed := 0.0
	while not enemy.get_spit_attack().is_casting() and elapsed < 5000.0:
		enemy.attack(STEP_MS, _hitbox(Vector2(300.0, 0.0)))
		elapsed += STEP_MS

	var glob := _attack_until_glob(enemy, Vector2(250.0, 120.0), 1000.0)

	assert_eq(glob.target, Vector2(250.0, 120.0))


func test_out_of_range_it_does_not_spit() -> void:
	var enemy := _def.spawn_enemy(1, Vector2.ZERO, 0.0) as SpitterDungeonEnemy

	assert_null(_attack_until_glob(enemy, Vector2(900.0, 0.0), 8000.0))
	assert_false(enemy.get_spit_attack().is_casting())


func test_it_stands_still_while_spitting_and_plays_the_cast() -> void:
	var enemy := _def.spawn_enemy(1, Vector2.ZERO, 0.0) as SpitterDungeonEnemy
	var elapsed := 0.0
	while not enemy.get_spit_attack().is_casting() and elapsed < 5000.0:
		enemy.attack(STEP_MS, _hitbox(Vector2(300.0, 0.0)))
		elapsed += STEP_MS

	enemy.move(100.0, Vector2(300.0, 0.0), Vector2(3000.0, 1688.0), 20.0, false)

	assert_eq(enemy.position, Vector2.ZERO)
	assert_true(enemy.get_spit_attack().is_casting())


func test_it_keeps_its_distance_like_an_archer() -> void:
	var enemy := _def.spawn_enemy(1, Vector2.ZERO, 0.0) as SpitterDungeonEnemy
	enemy.has_entered_world = true

	enemy.move(100.0, Vector2(100.0, 0.0), Vector2(3000.0, 1688.0), 20.0, false)

	assert_lt(enemy.position.x, 0.0, "zu nah: weicht zurück")


func test_it_never_becomes_an_elite_and_has_its_own_archetype() -> void:
	assert_false(_def.can_become_elite())
	assert_eq(_def.get_archetype(), EnemyDef.Archetype.SPITTER)
	assert_eq(_def.get_archetype() & EnemyDef.ALL_ARCHETYPES, 0, "kein Affix passt")
