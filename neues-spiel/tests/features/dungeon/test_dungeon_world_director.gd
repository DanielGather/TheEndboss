extends DungeonWorldTestCase

# Neu (PRD_Dungeon_Skalierung 7 und Akzeptanzkriterien 9 und 12): Die Welt spawnt im Modus
# `DIRECTOR` aus dem Pool des Dungeons, im Modus `HYBRID` zusätzlich die festen Wellen, und im Modus
# `SCRIPTED` keinen Director.

const SECONDS_TO_PLAY: int = 10
const FRAME_STEP_S: float = 0.1


func _use_director_dungeon(mode: DungeonDef.SpawnMode) -> void:
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 1000.0
	dungeon.end_condition = timer
	dungeon.spawn_mode = mode
	dungeon.enemy_pool = [DirectorFixture.build_entry("skeleton_melee")] as Array[EnemyPoolEntry]


## Wie viele Gegner bis jetzt entstanden sind (lebende und besiegte).
func _spawned_count(world: DungeonWorld) -> int:
	return world.get_horde().get_alive_count() + world.get_run().get_kills()


func _play_seconds(world: DungeonWorld, seconds: int) -> void:
	for step in roundi(seconds / FRAME_STEP_S):
		world.run_frame(FRAME_STEP_S)


func test_the_director_spawns_enemies_from_the_pool() -> void:
	_use_director_dungeon(DungeonDef.SpawnMode.DIRECTOR)
	var world := build_world()

	_play_seconds(world, SECONDS_TO_PLAY)

	assert_gt(_spawned_count(world), 0)
	for enemy in world.get_horde().get_enemies():
		assert_eq(enemy.get_def().id, "skeleton_melee")


func test_the_director_waits_for_the_start_delay() -> void:
	_use_director_dungeon(DungeonDef.SpawnMode.DIRECTOR)
	var world := build_world()

	_play_seconds(world, 1)

	assert_eq(_spawned_count(world), 0, "Die Schonfrist der echten Config sind 2 Sekunden")


func test_a_scripted_dungeon_has_no_director() -> void:
	dungeon.enemy_pool = [DirectorFixture.build_entry("skeleton_melee")] as Array[EnemyPoolEntry]
	without_waves()
	var world := build_world()

	_play_seconds(world, SECONDS_TO_PLAY)

	assert_eq(_spawned_count(world), 0, "SCRIPTED liest den Pool nicht")


func test_a_hybrid_dungeon_spawns_the_waves_and_the_pool() -> void:
	_use_director_dungeon(DungeonDef.SpawnMode.HYBRID)
	var wave := DungeonConfigFixture.build_wave(0.0, 1000.0)
	wave.spawns[0].enemy_id = "goblin_ranged"
	wave.spawns[0].count = 3
	wave.spawns[0].interval_ms = 100.0
	dungeon.scripted_waves = [wave] as Array[DungeonWaveDef]
	var world := build_world()

	_play_seconds(world, SECONDS_TO_PLAY)

	var archers := 0
	for enemy in world.get_horde().get_enemies():
		archers += 1 if enemy.get_def().id == "goblin_ranged" else 0
	assert_gt(_spawned_count(world), 3, "mehr als die drei festen Gegner")
	assert_gt(archers + world.get_run().get_kills(), 0)


func test_the_same_seed_gives_the_same_spawns() -> void:
	config.debug_rng_seed = 4242
	_use_director_dungeon(DungeonDef.SpawnMode.DIRECTOR)
	var world_a := build_unseeded_world()
	_play_seconds(world_a, SECONDS_TO_PLAY)
	var positions_a := _positions_of(world_a)

	var world_b := build_unseeded_world()
	_play_seconds(world_b, SECONDS_TO_PLAY)

	assert_eq(_positions_of(world_b), positions_a)
	assert_gt(positions_a.size(), 0)


func build_unseeded_world() -> DungeonWorld:
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	world.content_override = build_content()
	world.rng_override = null
	add_child_autofree(world)
	world.set_process(false)
	world.start_run()
	return world


func _positions_of(world: DungeonWorld) -> PackedVector2Array:
	var positions := PackedVector2Array()
	for enemy in world.get_horde().get_enemies():
		positions.append(enemy.position)
	return positions
