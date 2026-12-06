extends DungeonWorldTestCase

# PRD_Beute_Fortschrittskette 15: der Beute-Teil des Dev-Panels. Goblin, Truhe und Eisen erscheinen
# neben der Figur, der Pech-Ausgleich des Laufs steht im Panel und lässt sich auf 0 setzen, der
# Schalter zeigt den Dummy-Dungeon. Feuerball aus, keine Wellen.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var copper := LootFixture.table([LootFixture.entry("ingot_copper", 0.0, 3, 3)])
	var loot := DungeonLootConfig.new()
	loot.treasure_goblin_table = copper
	loot.bronze_chest_tables = [copper] as Array[LootTableDef]
	loot.silver_chest_tables = [copper] as Array[LootTableDef]
	loot.gold_chest_tables = [copper] as Array[LootTableDef]
	dungeon.loot = loot


func _section(world: DungeonWorld) -> DevLootSection:
	return (world.get_node("%DevPanel") as DevUpgradePanel).get_loot_section()


func test_the_goblin_button_brings_a_goblin_at_once() -> void:
	var world := build_world()

	_section(world).goblin_requested.emit()

	var goblins := world.get_horde().get_enemies().filter(
		func(enemy: DungeonEnemy) -> bool: return enemy is TreasureGoblinDungeonEnemy
	)
	assert_eq(goblins.size(), 1)


func test_a_chest_button_drops_a_chest_of_its_tier_next_to_the_player() -> void:
	var world := build_world()

	_section(world).chest_requested.emit(ChestTier.Tier.GOLD)

	var chests := world.get_loot().get_chest_field().get_chests()
	assert_eq(chests.size(), 1)
	assert_eq(chests[0].chest.tier, ChestTier.Tier.GOLD)


func test_the_iron_button_drops_ore_and_ingots() -> void:
	var world := build_world()

	_section(world).iron_requested.emit()

	var dropped: Dictionary[String, int] = {}
	for item in world.get_loot().get_item_drops().get_drops():
		dropped[item.drop.item_id] = item.drop.quantity
	assert_eq(dropped, {"raw_ore_iron": 20, "ingot_iron": 10} as Dictionary[String, int])


func test_the_pity_is_shown_and_can_be_reset() -> void:
	var world := build_world()
	world.get_loot().get_pity().record_attempt("chest_gold", false)
	world.get_loot().get_pity().record_attempt("chest_gold", false)
	var section := _section(world)
	section.hide()
	section.show()
	assert_string_contains(section.get_pity_text(), "chest_gold 2")

	section.pity_reset_requested.emit()

	assert_eq(world.get_loot().get_pity().get_misses("chest_gold"), 0)
	assert_string_contains(section.get_pity_text(), "chest_gold 0")


func test_consumables_can_be_given_and_cleared_and_a_banish_added() -> void:
	var world := build_world()
	var section := _section(world)

	section.consumables_give_requested.emit()
	assert_eq(
		GameState.get_consumable_stock(),
		{"wuerfelmarke": 10, "bannsiegel": 10, "startfunke": 10} as Dictionary[String, int]
	)
	section.consumables_clear_requested.emit()
	assert_eq(GameState.get_consumable_stock(), {} as Dictionary[String, int])
	section.banish_give_requested.emit()
	assert_eq(world.get_run().get_leveling().get_upgrades().extra_banishes, 1)


func test_the_switch_shows_the_dummy_dungeon() -> void:
	var world := build_world()

	_section(world).dummy_toggled.emit(true)

	assert_true(dev_config.show_dummy_dungeon)


func test_the_gear_button_drops_a_rolled_piece_next_to_the_player() -> void:
	dungeon.loot.gear = load("res://src/config/loot/crypt/crypt_gear.tres") as GearDropConfig
	var world := build_world()

	_section(world).gear_requested.emit()

	var drops := world.get_loot().get_item_drops().get_drops()
	assert_eq(drops.size(), 1)
	assert_not_null(drops[0].drop.gear)
	assert_false(drops[0].drop.gear.is_starter, "ein Fund, kein Start-Teil")


func test_the_gear_button_does_nothing_in_a_dungeon_without_gear() -> void:
	var world := build_world()

	_section(world).gear_requested.emit()

	assert_eq(world.get_loot().get_item_drops().get_drops().size(), 0)
