extends GutTest

# PRD_Beute_Fortschrittskette 7.3 und 7.4 in der Horde: Ein entkommender Goblin ist kein Ziel, ein
# entkommener verlässt die Horde ohne Tod (seine Stelle steht in `HordeStep.escapes`), Spritzer
# stehen in `HordeStep.spills`, und beim Auseinanderschieben bleibt er, wo er ist.

const WORLD_CENTER: Vector2 = Vector2(1500.0, 800.0)

var _content: GameContent
var _config: DungeonConfig
var _horde: EnemyHorde


func before_each() -> void:
	_content = SaveFixture.load_content()
	_config = DungeonConfigFixture.build_config()
	_horde = EnemyHorde.new()


func _spawn_goblin(position: Vector2) -> TreasureGoblinDungeonEnemy:
	var def := _content.dungeon.treasure_goblin.goblin.duplicate() as TreasureGoblinDef
	def.hp = 100.0
	var goblin := _horde.spawn(def, position, LootFixture.seeded(1)) as TreasureGoblinDungeonEnemy
	goblin.prepare(_config.world_size, 2)
	goblin.has_entered_world = true
	return goblin


func _update(frames: int) -> Array[HordeStep]:
	var steps: Array[HordeStep] = []
	var player := CircleHitbox.create(Vector2(100.0, 100.0), 24.0)
	for frame in frames:
		steps.append(_horde.update(16.0, player, _config, LootFixture.seeded(frame)))
	return steps


func test_an_escaping_goblin_is_no_target_and_an_escaped_one_leaves_without_a_death() -> void:
	var goblin := _spawn_goblin(WORLD_CENTER)
	_update(ceili(15100.0 / 16.0))
	assert_eq(_horde.get_targets().size(), 0, "beim Entkommen kein Ziel")

	var steps := _update(ceili(1200.0 / 16.0))

	assert_eq(_horde.get_alive_count(), 0)
	var escapes: Array[Vector2] = []
	var deaths := 0
	for step in steps:
		escapes.append_array(step.escapes)
		deaths += step.deaths.size()
	assert_eq(escapes, [goblin.position] as Array[Vector2])
	assert_eq(deaths, 0)


func test_spills_come_with_the_step() -> void:
	var goblin := _spawn_goblin(WORLD_CENTER)
	_horde.apply_damage(goblin.id, 45.0)

	var step := _update(1)[0]

	assert_eq(step.spills.size(), 2, "45 % verloren: zwei Schwellen")
	assert_eq(step.spills[0], goblin.position)


func test_the_goblin_is_not_pushed_apart_from_other_enemies() -> void:
	_config.enemies_collide_with_each_other = true
	var goblin := _spawn_goblin(WORLD_CENTER)
	var skeleton := _horde.spawn(
		_content.dungeon.get_enemy("skeleton_melee"), WORLD_CENTER, LootFixture.seeded(3)
	)
	skeleton.has_entered_world = true

	_update(1)

	assert_eq(goblin.position, WORLD_CENTER, "spottet und wird nicht weggeschoben")
