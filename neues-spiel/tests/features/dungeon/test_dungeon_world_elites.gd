extends DungeonWorldTestCase

# Neu (PRD_Dungeon_Skalierung 8 und Akzeptanzkriterien 15 und 17): Die Welt spawnt Elites mit den
# Elite-Multiplikatoren und Affixen, zeigt sie mit Ring und größerem Bild, und die Explosion des
# Affixes "Explosiv" warnt sichtbar, trifft die Figur im Radius und verschwindet.


## Die Welt, in der jeder Gegner ein Elite mit dem Affix "Explosiv" wird (Chance 1).
func _build_elite_world() -> DungeonWorld:
	var real := game_content.dungeon
	var elite := real.elite.duplicate_deep() as EliteConfig
	elite.base_chance = 1.0
	elite.max_chance = 1.0
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	var content := build_content()
	content.elite = elite
	world.content_override = content
	world.rng_override = seeded(4)
	add_child_autofree(world)
	world.set_process(false)
	world.start_run()
	return world


func test_every_spawned_enemy_is_an_elite_with_the_explosive_affix_at_chance_one() -> void:
	var dungeon_wave := DungeonConfigFixture.build_wave(0.0, 1000.0)
	dungeon_wave.spawns[0].count = 3
	dungeon_wave.spawns[0].interval_ms = 100.0
	dungeon.scripted_waves = [dungeon_wave] as Array[DungeonWaveDef]
	var world := _build_elite_world()

	play_frames(world, 30)

	var enemies := world.get_horde().get_enemies()
	assert_gt(enemies.size(), 0)
	for enemy in enemies:
		assert_not_null(enemy.elite)
		assert_eq(enemy.elite.affixes.size(), 1)
		assert_eq(enemy.elite.affixes[0].id, "explosive")
		assert_eq(enemy.get_def().hp > game_content.dungeon.get_enemy("skeleton_melee").hp, true)


func test_an_elite_has_four_times_the_hp_and_the_bigger_size() -> void:
	without_waves()
	var world := _build_elite_world()
	var base_hp := game_content.dungeon.get_enemy("skeleton_melee").hp

	var enemy := world.get_horde().spawn(
		world._enemy_scaling.scale("skeleton_melee", 0.0, true),
		Vector2(100.0, 100.0),
		seeded(1),
		EliteRoll.build(
			world._enemy_scaling.get_elite(),
			game_content.dungeon.affixes,
			game_content.dungeon.get_enemy("skeleton_melee"),
			1,
			1.5,
			seeded(1)
		)
	)

	assert_almost_eq(enemy.hp, base_hp * 4.0, 0.001)
	assert_almost_eq(enemy.get_size_scale(), 1.35, 0.001)


func test_the_view_of_an_elite_has_a_ring_and_is_bigger() -> void:
	without_waves()
	var world := _build_elite_world()
	var normal := spawn_enemy(world, "skeleton_melee", Vector2(100.0, 100.0))
	var elite_info := EliteInfo.create(
		game_content.dungeon.affixes, game_content.dungeon.elite, 1.0
	)
	var elite := world.get_horde().spawn(
		game_content.dungeon.get_enemy("skeleton_melee"),
		Vector2(400.0, 400.0),
		seeded(2),
		elite_info
	)
	world.get_enemy_views().sync(world.get_horde())

	var normal_view := world.get_enemy_views().get_enemy_view(normal.id)
	var elite_view := world.get_enemy_views().get_enemy_view(elite.id)

	assert_false(_has_marks(normal_view))
	assert_true(_has_marks(elite_view))
	assert_almost_eq(
		elite_view.get_sprite().scale.y, normal_view.get_sprite().scale.y * 1.35, 0.001
	)


func _has_marks(view: EnemyView) -> bool:
	for child in view.get_children():
		if child is EliteMarks:
			return true
	return false


func test_a_killed_explosive_elite_warns_then_hits_a_player_nearby() -> void:
	without_waves()
	var world := _build_elite_world()
	var elite_info := EliteInfo.create(
		game_content.dungeon.affixes, game_content.dungeon.elite, 1.0
	)
	var player_position := world.get_player().position
	var elite := world.get_horde().spawn(
		game_content.dungeon.get_enemy("skeleton_melee"),
		player_position + Vector2(40.0, 0.0),
		seeded(2),
		elite_info
	)
	elite.has_entered_world = true
	elite.hp = 0.0
	var hp_before := world.get_player_vitals().hp

	world.run_frame(FRAME_S)
	assert_eq(world.get_horde().get_explosions().size(), 1, "die Explosion wartet")
	assert_eq(world.get_enemy_views().get_explosion_view_count(), 1, "und ist zu sehen")
	assert_eq(world.get_player_vitals().hp, hp_before, "noch kein Schaden in der Vorwarnung")

	for _frame in 20:
		world.run_frame(0.05)

	assert_lt(world.get_player_vitals().hp, hp_before, "die Explosion hat getroffen")


func test_the_explosion_view_disappears_after_the_flash() -> void:
	without_waves()
	var world := _build_elite_world()
	var elite_info := EliteInfo.create(
		game_content.dungeon.affixes, game_content.dungeon.elite, 1.0
	)
	var elite := world.get_horde().spawn(
		game_content.dungeon.get_enemy("skeleton_melee"),
		Vector2(2900.0, 1600.0),
		seeded(2),
		elite_info
	)
	elite.has_entered_world = true
	elite.hp = 0.0

	for _frame in 40:
		world.run_frame(0.05)

	assert_eq(world.get_horde().get_explosions().size(), 0)
	assert_eq(world.get_enemy_views().get_explosion_view_count(), 0)
