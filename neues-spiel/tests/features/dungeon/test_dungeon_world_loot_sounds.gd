extends DungeonWorldTestCase

# PRD_Beute_Fortschrittskette 7 und 10: Der Schatz-Goblin ist beim Erscheinen und beim Entkommen zu
# hören, sein Tod spielt den Klang seltener Beute; eine Truhe ist beim Fallen und beim Einsammeln zu
# hören. Die Klänge stehen als Ereignisse in `audio_config.tres` (`SoundEvent.Id`). Feuerball aus,
# keine Wellen; Goblin nach 1 s sicher, Truhen von Elites immer (Bronze, 3 Kupferbarren).

const FRAMES_PER_SECOND: int = 63
const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)
const PROBED: Array[SoundEvent.Id] = [
	SoundEvent.Id.GOBLIN_SPAWN,
	SoundEvent.Id.GOBLIN_ESCAPE,
	SoundEvent.Id.RARE_DROP,
	SoundEvent.Id.CHEST_DROP,
	SoundEvent.Id.CHEST_COLLECT,
]


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe(PROBED)
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	treasure_goblin.enabled = true
	treasure_goblin.first_check_s = 1.0
	treasure_goblin.first_goblin_guaranteed_run = 1
	chests.elite_chest_chance = 1.0
	var copper := LootFixture.table([LootFixture.entry("ingot_copper", 0.0, 3, 3)])
	var loot := DungeonLootConfig.new()
	loot.treasure_goblin_table = copper
	loot.bronze_chest_tables = [copper] as Array[LootTableDef]
	loot.silver_chest_tables = [copper] as Array[LootTableDef]
	loot.gold_chest_tables = [copper] as Array[LootTableDef]
	dungeon.loot = loot


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _voices(event: SoundEvent.Id) -> int:
	return AudioTestHelper.count_voices(event)


func _find_goblin(world: DungeonWorld) -> TreasureGoblinDungeonEnemy:
	for enemy in world.get_horde().get_enemies():
		if enemy is TreasureGoblinDungeonEnemy:
			return enemy as TreasureGoblinDungeonEnemy
	return null


func _kill_elite(world: DungeonWorld) -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [] as Array[ItemDropDef]
	var elite := EliteInfo.create([] as Array[AffixDef], game_content.dungeon.elite, 1.0)
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2), elite)
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func test_the_goblin_is_heard_when_he_appears() -> void:
	var world := build_world()

	play_frames(world, FRAMES_PER_SECOND + 5)

	assert_not_null(_find_goblin(world))
	assert_eq(_voices(SoundEvent.Id.GOBLIN_SPAWN), 1)


func test_his_escape_is_heard() -> void:
	var world := build_world()
	play_frames(world, FRAMES_PER_SECOND + 5)

	for frame in FRAMES_PER_SECOND * 17:
		world.run_frame(FRAME_S)
		if _voices(SoundEvent.Id.GOBLIN_ESCAPE) > 0:
			break

	assert_eq(_voices(SoundEvent.Id.GOBLIN_ESCAPE), 1)


func test_his_death_plays_the_rare_loot_sound() -> void:
	var world := build_world()
	play_frames(world, FRAMES_PER_SECOND + 5)
	var goblin := _find_goblin(world)

	world.get_horde().apply_damage(goblin.id, 1000000.0)
	world.run_frame(FRAME_S)

	assert_eq(_voices(SoundEvent.Id.RARE_DROP), 1)


func test_a_chest_is_heard_when_it_falls_and_when_it_is_collected() -> void:
	var world := build_world()

	_kill_elite(world)
	assert_eq(_voices(SoundEvent.Id.CHEST_DROP), 1)
	play_frames(world, 40)
	var chest := world.get_loot().get_chest_field().get_chests()[0]
	world.get_player().place_at(chest.get_display_position())
	play_frames(world, 1)

	assert_eq(_voices(SoundEvent.Id.CHEST_COLLECT), 1)
