extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Eine Gold-Truhe in der echten Welt bringt
# mit ihrer Chance eine Runentafel (hier 100 %), die nach dem Einsammeln zur Beute des Laufs zählt;
# kennt der Spieler schon alle Wörter, fällt keine. Truhen hier: immer Gold mit 10 Kupferbarren
# (dazu vielleicht ein Relikt).
# Feuerball aus, keine Wellen.

const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)

var _real_tablet: RuneTabletConfig


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	chests.elite_chest_chance = 1.0
	chests.weight_bronze = 0.0
	chests.weight_silver = 0.0
	chests.weight_gold = 1.0
	var loot := DungeonLootConfig.new()
	var copper := LootFixture.table([LootFixture.entry("ingot_copper", 0.0, 10, 10)])
	loot.bronze_chest_tables = [copper] as Array[LootTableDef]
	loot.silver_chest_tables = [copper] as Array[LootTableDef]
	loot.gold_chest_tables = [copper] as Array[LootTableDef]
	dungeon.loot = loot
	_real_tablet = game_content.runes.words.tablet
	var tablet := _real_tablet.duplicate() as RuneTabletConfig
	tablet.gold_chest_chance = 1.0
	game_content.runes.words.tablet = tablet


func after_each() -> void:
	game_content.runes.words.tablet = _real_tablet
	super.after_each()


func _kill_elite(world: DungeonWorld) -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [] as Array[ItemDropDef]
	var elite := EliteInfo.create([] as Array[AffixDef], game_content.dungeon.elite, 1.0)
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2), elite)
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func _collect_first_chest(world: DungeonWorld) -> void:
	var field_chests := world.get_loot().get_chest_field().get_chests()
	assert_eq(field_chests.size(), 1)
	assert_eq(field_chests[0].chest.tier, ChestTier.Tier.GOLD)
	play_frames(world, 40)
	world.get_player().place_at(field_chests[0].get_display_position())
	play_frames(world, 1)


func test_a_gold_chest_brings_a_rune_tablet_into_the_loot_of_the_run() -> void:
	var world := build_world()
	_kill_elite(world)

	_collect_first_chest(world)

	var run_loot := world.get_run().get_loot()
	assert_eq(run_loot.get("ingot_copper", 0), 10, "der Inhalt der Truhe")
	assert_eq(run_loot.get(_real_tablet.item_id, 0), 1)


func test_with_every_word_known_no_tablet_drops() -> void:
	var save_data := SaveData.create_new(game_content)
	var known := PackedStringArray()
	for word in game_content.runes.words.words:
		known.append(String(word.id))
	start_game_with(
		save_data.with_meta_progression(save_data.meta_progression.with_known_rune_words(known))
	)
	var world := build_world()
	_kill_elite(world)

	_collect_first_chest(world)

	var run_loot := world.get_run().get_loot()
	assert_eq(run_loot.get("ingot_copper", 0), 10, "der Inhalt der Truhe")
	assert_false(run_loot.has(_real_tablet.item_id))
