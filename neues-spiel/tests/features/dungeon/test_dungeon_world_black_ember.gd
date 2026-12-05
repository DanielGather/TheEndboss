extends DungeonWorldTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 5, Etappe 3): Ein erlegter Elite lässt mit seiner Chance
# Schwarzglut fallen, der Schatz-Goblin mit seiner. Sie liegt wie andere Beute im Feld, blitzt als
# seltener Fund auf („Schwarzglut!“) und zählt nach dem Einsammeln zur Beute des Laufs. Eigener
# Zufall (Seed des Laufs + 8): Die übrige Beute bleibt gleich. Feuerball aus, keine Wellen.

const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)
const BLACK_EMBER: String = "black_ember"

var _real_config: BlackEmberConfig
var _config: BlackEmberConfig


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.RARE_DROP] as Array[SoundEvent.Id])
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	_real_config = game_content.runes.black_ember
	_config = _real_config.duplicate() as BlackEmberConfig
	game_content.runes.black_ember = _config


func after_each() -> void:
	game_content.runes.black_ember = _real_config
	AudioTestHelper.restore()
	super.after_each()


func _kill(world: DungeonWorld, enemy_def: EnemyDef, is_elite: bool) -> void:
	enemy_def.drops = [] as Array[ItemDropDef]
	var elite: EliteInfo = null
	if is_elite:
		elite = EliteInfo.create([] as Array[AffixDef], game_content.dungeon.elite, 1.0)
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2), elite)
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func _goblin() -> TreasureGoblinDef:
	var goblin_def := game_content.dungeon.treasure_goblin.goblin.duplicate() as TreasureGoblinDef
	goblin_def.hp = 10.0
	return goblin_def


func _dropped_ids(world: DungeonWorld) -> Array[String]:
	var item_ids: Array[String] = []
	for field_drop in world.get_loot().get_item_drops().get_drops():
		item_ids.append(field_drop.drop.item_id)
	return item_ids


func _hint_texts(world: DungeonWorld) -> Array[String]:
	var texts: Array[String] = []
	for number in world.get_node("%DamageNumbers").get_children():
		texts.append((number.get_node("%Label") as Label).text)
	return texts


func test_an_elite_drops_black_ember_that_flashes_and_counts_as_loot() -> void:
	_config.elite_chance = 1.0
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), true)

	assert_eq(_dropped_ids(world), [BLACK_EMBER] as Array[String])
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RARE_DROP), 1)
	assert_has(_hint_texts(world), "Schwarzglut!")
	var drop := world.get_loot().get_item_drops().get_drops()[0]
	play_frames(world, 30)
	world.get_player().place_at(drop.pickup.rest_position)
	play_frames(world, 60)
	assert_eq(world.get_run().get_loot().get(BLACK_EMBER, 0), 1)


func test_a_normal_enemy_never_drops_black_ember() -> void:
	_config.elite_chance = 1.0
	_config.goblin_chance = 1.0
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), false)

	assert_eq(_dropped_ids(world), [] as Array[String])


func test_without_chance_the_elite_drops_none() -> void:
	_config.elite_chance = 0.0
	var world := build_world()

	_kill(world, EnemyFixture.build_melee(), true)

	assert_does_not_have(_dropped_ids(world), BLACK_EMBER)


func test_the_treasure_goblin_drops_black_ember_with_its_chance() -> void:
	_config.goblin_chance = 1.0
	var world := build_world()

	_kill(world, _goblin(), false)

	assert_has(_dropped_ids(world), BLACK_EMBER)


func test_the_black_ember_does_not_shift_the_other_drops() -> void:
	var loot := DungeonLootConfig.new()
	loot.elite_bonus_table = LootFixture.table(
		[], [LootFixture.entry("glow_coal", 50.0), LootFixture.entry("bone_dust", 50.0)]
	)
	dungeon.loot = loot
	_config.elite_chance = 0.0
	var without := build_world()
	for kill_index in 6:
		_kill(without, EnemyFixture.build_melee(), true)
	_config.elite_chance = 1.0
	var with_ember := build_world()
	for kill_index in 6:
		_kill(with_ember, EnemyFixture.build_melee(), true)

	var other_drops: Array[String] = []
	for item_id in _dropped_ids(with_ember):
		if item_id != BLACK_EMBER:
			other_drops.append(item_id)
	assert_eq(other_drops, _dropped_ids(without))
	assert_eq(_dropped_ids(with_ember).count(BLACK_EMBER), 6)
