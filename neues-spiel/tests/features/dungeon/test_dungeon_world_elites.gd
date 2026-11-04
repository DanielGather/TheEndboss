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
	content.affixes = [real.get_affix("explosive")] as Array[AffixDef]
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
	assert_almost_eq(
		enemy.get_size_scale(), game_content.dungeon.elite.multipliers.size_scale, 0.001
	)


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
		elite_view.get_sprite().scale.y,
		normal_view.get_sprite().scale.y * elite_info.size_scale,
		0.001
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


func test_a_killed_splitting_elite_becomes_two_smaller_copies_with_its_ring() -> void:
	without_waves()
	var world := _build_elite_world()
	var skeleton := game_content.dungeon.get_enemy("skeleton_melee")
	var affixes: Array[AffixDef] = [game_content.dungeon.get_affix("splitting")]
	var elite_info := EliteInfo.create(affixes, game_content.dungeon.elite, 1.0)
	var elite := world.get_horde().spawn(skeleton, Vector2(1500.0, 300.0), seeded(2), elite_info)
	elite.has_entered_world = true
	elite.hp = 0.0

	world.run_frame(FRAME_S)

	var children := world.get_horde().get_enemies()
	assert_eq(children.size(), 2)
	for child in children:
		assert_not_null(child.elite, "die Kopie behält den Elite-Look")
		assert_eq(child.elite.get_outline_color(), affixes[0].color, "Ring in der Farbe des Elites")
		assert_eq(child.elite.affixes.size(), 0, "aber keine Affixe")
		assert_eq(child.get_affix_runtimes().size(), 0)
		assert_almost_eq(child.hp, skeleton.hp * 1.2, 0.01)
		assert_almost_eq(child.get_size_scale(), 0.9, 0.001)
	assert_eq(world.get_run().get_kills(), 1, "nur der Elite zählt als getötet")


func test_the_ring_of_a_copy_is_drawn() -> void:
	without_waves()
	var world := _build_elite_world()
	var affixes: Array[AffixDef] = [game_content.dungeon.get_affix("splitting")]
	var elite_info := EliteInfo.create(affixes, game_content.dungeon.elite, 1.0)
	var elite := world.get_horde().spawn(
		game_content.dungeon.get_enemy("skeleton_melee"),
		Vector2(1500.0, 300.0),
		seeded(2),
		elite_info
	)
	elite.has_entered_world = true
	elite.hp = 0.0

	world.run_frame(FRAME_S)
	world.run_frame(FRAME_S)

	var marks := world.find_children("*", "EliteMarks", true, false)
	assert_eq(marks.size(), 2, "ein Ring je Kopie")


func test_the_copies_of_a_split_do_not_split_again() -> void:
	without_waves()
	var world := _build_elite_world()
	var affixes: Array[AffixDef] = [game_content.dungeon.get_affix("splitting")]
	var elite_info := EliteInfo.create(affixes, game_content.dungeon.elite, 1.0)
	var elite := world.get_horde().spawn(
		game_content.dungeon.get_enemy("skeleton_melee"),
		Vector2(1500.0, 300.0),
		seeded(2),
		elite_info
	)
	elite.has_entered_world = true
	elite.hp = 0.0
	world.run_frame(FRAME_S)

	for child in world.get_horde().get_enemies():
		child.hp = 0.0
	world.run_frame(FRAME_S)

	assert_eq(world.get_horde().get_enemies().size(), 0)
