extends DungeonWorldTestCase

# PRD_Beute_Fortschrittskette 4.4, 5 und 6 in der Welt: Ein Elite würfelt zusätzlich den
# Elite-Zusatz des Dungeons; er fällt wie ein Drop ins Feld. Der Pech-Ausgleich beginnt mit dem
# Spielstand, zählt jeden Versuch und wird am Ende gebucht; das erste Eisenerz merkt sich der
# Spielstand. Feuerball aus, Gegner ohne eigene Drops, die Gegner tötet der Test selbst.

const KEY: String = "crypt_iron_elite"
const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


## Der Dungeon bekommt einen Elite-Zusatz: Eisenerz mit dieser Chance und dem Pech-Ausgleich.
func _with_iron_bonus(chance_percent: float) -> void:
	var iron := LootFixture.entry("raw_ore_iron", chance_percent)
	iron.pity_key = KEY
	var loot := DungeonLootConfig.new()
	loot.elite_bonus_table = LootFixture.table([], [iron])
	dungeon.loot = loot


func _kill(world: DungeonWorld, is_elite: bool) -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [] as Array[ItemDropDef]
	var elite: EliteInfo = null
	if is_elite:
		elite = EliteInfo.create([] as Array[AffixDef], game_content.dungeon.elite, 1.0)
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2), elite)
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func _dropped_item_ids(world: DungeonWorld) -> Array[String]:
	var item_ids: Array[String] = []
	for item in world.get_loot().get_item_drops().get_drops():
		item_ids.append(item.drop.item_id)
	return item_ids


func test_an_elite_drops_the_bonus_into_the_field() -> void:
	_with_iron_bonus(100.0)
	var world := build_world()

	_kill(world, true)

	assert_eq(_dropped_item_ids(world), ["raw_ore_iron"] as Array[String])


func test_a_normal_enemy_drops_no_bonus() -> void:
	_with_iron_bonus(100.0)
	var world := build_world()

	_kill(world, false)

	assert_eq(_dropped_item_ids(world), [] as Array[String])


func test_every_elite_counts_for_the_pity_and_the_end_books_it() -> void:
	_with_iron_bonus(0.0)
	var world := build_world()

	_kill(world, true)
	_kill(world, true)
	assert_eq(world.get_loot().get_pity().get_misses(KEY), 2)
	give_up(world)

	assert_eq(GameState.get_meta_progression().loot_pity, {KEY: 2} as Dictionary[String, int])


func test_the_pity_starts_from_the_save() -> void:
	start_game_with(
		SaveData.create_new(game_content).with_meta_progression(
			MetaProgressionState.create(
				0, PackedStringArray(), {KEY: 60} as Dictionary[String, int]
			)
		)
	)
	_with_iron_bonus(0.0)
	var world := build_world()

	_kill(world, true)

	assert_eq(_dropped_item_ids(world), ["raw_ore_iron"] as Array[String], "nach 60 Fehlversuchen")


func test_the_first_iron_ore_of_a_run_is_remembered() -> void:
	var world := build_world()
	world.get_run().collect_loot("raw_ore_iron", 1)

	give_up(world)

	assert_true(GameState.get_meta_progression().first_iron_found)
