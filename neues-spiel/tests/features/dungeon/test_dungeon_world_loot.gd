extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts, ExpOrbController.ts und
# ItemDropController.ts): Ein Toter lässt einen EXP-Orb und seine Drops fallen; die Figur sammelt
# sie ein, wenn sie sie erreichen; EXP heben das Level, Items gehen in die Beute des Laufs und
# werden erst am Ende gebucht. Feuerball aus (Dev-Schalter), die Gegner tötet der Test selbst; bei
# der Figur gestorben, landet alles sicher im Aufnahmeradius (Streuung höchstens 24 je Achse, Radius
# 40).


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


## Ein Skelett, das sicher Kupfererz (Menge 2) fallen lässt.
func _sure_dropper() -> MeleeEnemyDef:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops[0].drop_chance_percent = 100.0
	enemy_def.drops[0].quantity_min = 2
	enemy_def.drops[0].quantity_max = 2
	return enemy_def


func _kill_at(world: DungeonWorld, enemy_def: EnemyDef, position: Vector2) -> void:
	var enemy := world.get_horde().spawn(enemy_def, position, seeded(2))
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func test_a_dead_enemy_drops_an_orb_with_its_xp_and_its_items() -> void:
	var world := build_world()
	var enemy_def := _sure_dropper()

	_kill_at(world, enemy_def, Vector2(800.0, 400.0))

	assert_eq(world.get_loot().get_exp_orbs().get_orbs().size(), 1)
	assert_eq(world.get_loot().get_exp_orbs().get_orbs()[0].xp_reward, 12)
	assert_eq(world.get_loot().get_exp_orbs().get_orbs()[0].pickup.origin, Vector2(800.0, 400.0))
	assert_eq(world.get_loot().get_item_drops().get_drops().size(), 1)
	assert_eq(world.get_loot().get_item_drops().get_drops()[0].drop.quantity, 2)
	assert_eq((world.get_node("%ExpOrbs") as ExpOrbsView).get_sprite_count(), 1)
	assert_eq((world.get_node("%ItemDrops") as ItemDropsView).get_display_count(), 1)


func test_the_player_collects_the_orb_and_gains_its_xp() -> void:
	var world := build_world()
	_kill_at(world, _sure_dropper(), world.get_player().position)

	play_frames(world, 60)

	assert_eq(world.get_loot().get_exp_orbs().get_orbs().size(), 0)
	assert_eq(world.get_run().get_leveling().get_level(), 2, "12 EXP: über der ersten Schwelle")
	assert_true(get_tree().paused, "das Level-up wartet")


func test_the_player_collects_the_items_into_the_loot_of_the_run() -> void:
	var world := build_world()
	_kill_at(world, _sure_dropper(), world.get_player().position)

	play_frames(world, 60)

	assert_eq(world.get_loot().get_item_drops().get_drops().size(), 0)
	assert_eq(world.get_run().get_loot(), {"raw_ore_copper": 2} as Dictionary[String, int])
	assert_eq(repository.saved_documents.size(), 0, "noch nicht gebucht")
	# Der Orb des Toten brachte ein Level-up: Solange es wartet, gibt es keine Pause zum Aufgeben.
	if not world.get_offered_choices().is_empty():
		world.choose_upgrade(world.get_offered_choices()[0].id)
	give_up(world)
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 2)


func test_loot_far_from_the_player_stays_on_the_floor() -> void:
	var world := build_world()
	_kill_at(world, _sure_dropper(), Vector2(300.0, 300.0))

	play_frames(world, 60)

	assert_eq(world.get_loot().get_exp_orbs().get_orbs().size(), 1)
	assert_eq(world.get_loot().get_item_drops().get_drops().size(), 1)
	assert_eq(world.get_run().get_loot(), {} as Dictionary[String, int])


func test_the_item_shows_its_icon_in_the_scale_of_the_config() -> void:
	var world := build_world()
	_kill_at(world, _sure_dropper(), Vector2(300.0, 300.0))
	var item := world.get_loot().get_item_drops().get_drops()[0]

	var display := (world.get_node("%ItemDrops") as ItemDropsView).get_display(item.id)

	assert_true(display is Sprite2D)
	assert_not_null((display as Sprite2D).texture)
	assert_eq(display.scale, Vector2.ONE * config.item_drop.sprite_scale)
	assert_eq(display.position, item.pickup.get_display_position())


func test_an_item_without_icon_shows_the_fallback_circle() -> void:
	var world := build_world()
	var enemy_def := _sure_dropper()
	enemy_def.drops[0].item_id = "ingot_mithril"
	_kill_at(world, enemy_def, Vector2(300.0, 300.0))
	var item := world.get_loot().get_item_drops().get_drops()[0]

	var display := (world.get_node("%ItemDrops") as ItemDropsView).get_display(item.id)

	assert_true(display is LootFallbackCircle, "Mithril hat noch kein Bild")
	assert_eq((display as LootFallbackCircle).radius, config.item_drop.fallback_radius_px)
