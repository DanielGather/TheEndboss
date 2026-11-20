extends DungeonWorldTestCase

# PRD_Beute_Fortschrittskette 8.1 und 8.1a in der Welt: Ein Elite hinterlässt mit seiner Chance eine
# Truhe (höchstens 3 je Lauf), der erlegte Schatz-Goblin immer eine (Silber oder Gold). Sie liegt im
# Feld, bis die Figur hinläuft; dann zählt ihr Inhalt zur Beute und der Zähler oben steigt. Was am
# Ende noch liegt, ist verloren; Eingesammeltes bleibt auch nach Tod oder Aufgeben. Feuerball aus,
# keine Wellen, die Gegner tötet der Test selbst. Truhen hier: immer Bronze mit 3 Kupferbarren
# (Silber 6, Gold 10).

const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	chests.elite_chest_chance = 1.0
	chests.weight_silver = 0.0
	chests.weight_gold = 0.0
	chests.gold_shift_per_tier = 0.0
	var loot := DungeonLootConfig.new()
	loot.bronze_chest_tables = [_copper(3)] as Array[LootTableDef]
	loot.silver_chest_tables = [_copper(6)] as Array[LootTableDef]
	loot.gold_chest_tables = [_copper(10)] as Array[LootTableDef]
	dungeon.loot = loot


func _copper(quantity: int) -> LootTableDef:
	return LootFixture.table([LootFixture.entry("ingot_copper", 0.0, quantity, quantity)])


func _kill(world: DungeonWorld, enemy_def: EnemyDef, is_elite: bool) -> void:
	enemy_def.drops = [] as Array[ItemDropDef]
	var elite: EliteInfo = null
	if is_elite:
		elite = EliteInfo.create([] as Array[AffixDef], game_content.dungeon.elite, 1.0)
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2), elite)
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func _field_chests(world: DungeonWorld) -> Array[FieldChest]:
	return world.get_loot().get_chest_field().get_chests()


func _walk_to_first_chest(world: DungeonWorld) -> void:
	play_frames(world, 40)
	world.get_player().place_at(_field_chests(world)[0].get_display_position())
	play_frames(world, 1)


func test_an_elite_leaves_a_chest_in_the_field() -> void:
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), true)

	assert_eq(_field_chests(world).size(), 1)
	assert_eq(_field_chests(world)[0].chest.tier, ChestTier.Tier.BRONZE)


func test_a_normal_enemy_leaves_no_chest() -> void:
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), false)

	assert_eq(_field_chests(world).size(), 0)


func test_at_most_three_elite_chests_per_run() -> void:
	var world := build_world()

	for elite in 5:
		_kill(world, EnemyFixture.build_melee(), true)

	assert_eq(_field_chests(world).size(), 3)


func test_a_dungeon_without_chest_tables_has_no_chests() -> void:
	dungeon.loot = null
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), true)

	assert_eq(_field_chests(world).size(), 0)


func test_the_chest_waits_until_the_player_walks_to_it() -> void:
	var world := build_world()
	_kill(world, EnemyFixture.build_melee(), true)

	play_frames(world, 200)
	assert_eq(_field_chests(world).size(), 1, "kommt nicht von selbst")
	_walk_to_first_chest(world)

	assert_eq(_field_chests(world).size(), 0)
	assert_eq(world.get_run().get_loot(), {"ingot_copper": 3} as Dictionary[String, int])
	assert_eq(world.get_loot().get_chest_log().collected.size(), 1)
	var hud := world.get_node("%Hud") as DungeonHud
	assert_eq(hud.get_chest_counter().text, "Truhen 1")
	assert_true(hud.get_chest_counter().visible)


func test_the_counter_stays_hidden_without_chests() -> void:
	var world := build_world()

	play_frames(world, 2)

	assert_false((world.get_node("%Hud") as DungeonHud).get_chest_counter().visible)


func test_a_chest_left_lying_is_lost_and_a_collected_one_is_kept_after_giving_up() -> void:
	var world := build_world()
	_kill(world, EnemyFixture.build_melee(), true)
	_walk_to_first_chest(world)
	world.get_player().place_at(Vector2(300.0, 300.0))
	_kill(world, EnemyFixture.build_melee(), true)

	give_up(world)

	var log := world.get_loot().get_chest_log()
	assert_eq([log.collected.size(), log.lost_count], [1, 1])
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 3, "nur die eingesammelte")


func test_a_victory_can_collect_the_lying_chests() -> void:
	chests.pickup.auto_collect_on_victory = true
	var world := build_world()
	_kill(world, EnemyFixture.build_melee(), true)

	world.get_loot().finish_chests(world.get_run(), true)

	var log := world.get_loot().get_chest_log()
	assert_eq([log.collected.size(), log.lost_count], [1, 0])
	assert_eq(world.get_run().get_loot(), {"ingot_copper": 3} as Dictionary[String, int])


func test_the_treasure_goblin_leaves_a_silver_chest() -> void:
	chests.goblin_gold_chance = 0.0
	var world := build_world()
	var goblin_def := game_content.dungeon.treasure_goblin.goblin.duplicate() as TreasureGoblinDef
	goblin_def.hp = 10.0

	_kill(world, goblin_def, false)

	assert_eq(_field_chests(world).size(), 1)
	assert_eq(_field_chests(world)[0].chest.tier, ChestTier.Tier.SILVER)


func test_switched_off_nothing_drops() -> void:
	chests.enabled = false
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), true)

	assert_eq(_field_chests(world).size(), 0)


func test_a_magnet_that_pulls_chests_collects_them() -> void:
	config.magnet.pulls_chests = true
	var world := build_world()
	_kill(world, EnemyFixture.build_melee(), true)
	for second in 60:
		world.run_frame(1.0)
	var magnet := (world.get_node("%Magnets") as DungeonMagnets).get_field().get_magnets()[0]

	world.get_player().place_at(magnet.pickup.rest_position)
	play_frames(world, 1)

	assert_eq(_field_chests(world).size(), 0)
	assert_eq(world.get_loot().get_chest_log().collected.size(), 1)


func test_without_pulls_chests_the_magnet_leaves_them() -> void:
	var world := build_world()
	_kill(world, EnemyFixture.build_melee(), true)
	for second in 60:
		world.run_frame(1.0)
	var magnet := (world.get_node("%Magnets") as DungeonMagnets).get_field().get_magnets()[0]

	world.get_player().place_at(magnet.pickup.rest_position)
	play_frames(world, 1)

	assert_eq(_field_chests(world).size(), 1)
