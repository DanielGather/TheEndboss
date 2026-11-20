extends DungeonWorldTestCase

# PRD_Beute_Fortschrittskette 7 in der Welt: Der Schatz-Goblin erscheint mit Ansage (hier nach 1 s
# und im ersten Lauf sicher), lässt bei 20 % verlorenem Leben einen Spritzer und beim Tod seinen
# Jackpot fallen, entkommt nach 15 s, und am Ende zählen Lauf und Goblins in die Account-Stats.
# Ohne Jackpot-Tabelle im Dungeon erscheint keiner. Feuerball aus, keine Wellen.

const FRAMES_PER_SECOND: int = 63


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	treasure_goblin.enabled = true
	treasure_goblin.first_check_s = 1.0
	treasure_goblin.first_goblin_guaranteed_run = 1
	var loot := DungeonLootConfig.new()
	loot.treasure_goblin_table = LootFixture.table([LootFixture.entry("ingot_copper", 0.0, 15, 15)])
	dungeon.loot = loot


func _find_goblin(world: DungeonWorld) -> TreasureGoblinDungeonEnemy:
	for enemy in world.get_horde().get_enemies():
		if enemy is TreasureGoblinDungeonEnemy:
			return enemy as TreasureGoblinDungeonEnemy
	return null


func _world_with_goblin() -> DungeonWorld:
	var world := build_world()
	play_frames(world, FRAMES_PER_SECOND + 5)
	return world


func test_the_goblin_appears_with_its_announcement_and_strength() -> void:
	var world := _world_with_goblin()

	var goblin := _find_goblin(world)
	assert_not_null(goblin)
	assert_eq(
		(world.get_node("%Hud") as DungeonHud).get_banner_text(),
		"Ein Schatz-Goblin ist aufgetaucht!"
	)
	var skeleton_hp := game_content.dungeon.get_enemy("skeleton_melee").hp
	# Stufe 1 nach 1 s: Das Skelett ist kaum gewachsen, daher die kleine Toleranz.
	assert_almost_eq(
		goblin.hp, skeleton_hp * 10.0, skeleton_hp * 0.5, "Skelett derselben Stufe × 10"
	)


func test_lost_life_spills_and_the_kill_drops_the_jackpot() -> void:
	var world := _world_with_goblin()
	var goblin := _find_goblin(world)
	var drops := world.get_loot().get_item_drops()
	var before := drops.get_drops().size()

	world.get_horde().apply_damage(goblin.id, goblin.hp * 0.25)
	world.run_frame(FRAME_S)
	assert_eq(drops.get_drops().size(), before + 1, "ein Spritzer: 1 Kupferbarren")

	world.get_horde().apply_damage(goblin.id, 1000000.0)
	world.run_frame(FRAME_S)
	var jackpot := drops.get_drops()[drops.get_drops().size() - 1]
	assert_eq([jackpot.drop.item_id, jackpot.drop.quantity], ["ingot_copper", 15])

	give_up(world)
	var goblins := GameState.get_account_stats().treasure_goblins
	assert_eq([goblins.seen, goblins.killed, goblins.escaped], [1, 1, 0])
	assert_eq(GameState.get_account_stats().dungeon_run_count, 1)


func test_an_untouched_goblin_escapes_after_15_seconds() -> void:
	var world := _world_with_goblin()

	play_frames(world, FRAMES_PER_SECOND * 17)

	assert_null(_find_goblin(world))
	give_up(world)
	var goblins := GameState.get_account_stats().treasure_goblins
	assert_eq([goblins.seen, goblins.killed, goblins.escaped], [1, 0, 1])


func test_without_a_jackpot_table_no_goblin_appears() -> void:
	dungeon.loot = null
	var world := build_world()

	play_frames(world, FRAMES_PER_SECOND * 2)

	assert_null(_find_goblin(world))
	give_up(world)
	assert_eq(GameState.get_account_stats().dungeon_run_count, 1, "der Lauf zählt trotzdem")
