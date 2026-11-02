extends DungeonWorldTestCase

# Neu (PRD_Dungeon_Skalierung 10, Schritt 13): Die Welt meldet den Boss des Dungeons einmal zur
# eingestellten Zeit (`boss_spawn_requested`), der Director ruht danach, und die Meldung, dass der
# Boss besiegt ist, beendet den Lauf mit der Endbedingung "Boss besiegt" als Sieg.


func _use_boss_dungeon() -> void:
	without_waves()
	dungeon.end_condition = BossKilledEndCondition.new()
	dungeon.boss = DungeonBossDef.new()
	dungeon.boss.boss_id = "warlock"
	dungeon.boss.spawn_at_sec = 5.0
	dungeon.spawn_mode = DungeonDef.SpawnMode.DIRECTOR
	dungeon.enemy_pool = [DirectorFixture.build_entry("skeleton_melee")] as Array[EnemyPoolEntry]


func test_the_boss_is_requested_once_at_its_time() -> void:
	_use_boss_dungeon()
	var world := build_world()
	watch_signals(world)

	for _second in 4:
		world.run_frame(1.0)
	assert_signal_not_emitted(world, "boss_spawn_requested")

	for _second in 4:
		world.run_frame(1.0)
	assert_signal_emit_count(world, "boss_spawn_requested", 1)
	assert_signal_emitted_with_parameters(world, "boss_spawn_requested", [dungeon.boss])


func test_the_director_rests_while_the_boss_lives() -> void:
	_use_boss_dungeon()
	var world := build_world()
	for _second in 6:
		world.run_frame(1.0)
	var spawned_before := world.get_horde().get_alive_count() + world.get_run().get_kills()

	for _frame in 100:
		world.run_frame(0.1)

	var spawned_after := world.get_horde().get_alive_count() + world.get_run().get_kills()
	assert_eq(spawned_after, spawned_before, "keine neuen Gegner aus dem Pool")


func test_reporting_the_boss_killed_wins_the_run() -> void:
	_use_boss_dungeon()
	var world := build_world()
	for _second in 6:
		world.run_frame(1.0)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)

	world.boss_hook.report_killed()
	world.run_frame(FRAME_S)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.ENDED)
	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.COMPLETED)
