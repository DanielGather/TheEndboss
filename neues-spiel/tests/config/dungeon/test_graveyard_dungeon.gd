extends GutTest

# PRD_Dungeon2_Friedhof (Wunsch von Daniel vom 29.11.2026): Dungeon 2 „Friedhof“ mit unendlicher
# Karte, nur Ghulen, Spawnen wie in der Krypta, freigeschaltet durch den Warlock. Eisenerz und sehr
# selten Eisenbarren kommen aus der Zusatzbeute des Dungeons (Elite, Truhen, Schatz-Goblin), nicht
# vom Ghul.

const GRAVEYARD_PATH: String = "res://src/config/dungeon/dungeons/graveyard.tres"
const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"
const GHOUL_PATH: String = "res://src/config/dungeon/enemies/ghoul.tres"

var _graveyard: DungeonDef


func before_each() -> void:
	_graveyard = load(GRAVEYARD_PATH) as DungeonDef


func test_the_graveyard_is_valid_and_part_of_the_content() -> void:
	assert_eq(_graveyard.validate(), [] as Array[String])
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	assert_not_null(content.get_dungeon("graveyard"))
	assert_eq(content.get_first_dungeon().id, "crypt", "die Krypta bleibt der erste Dungeon")


func test_the_graveyard_is_an_endless_map_with_only_ghouls() -> void:
	assert_eq(_graveyard.display_name, "Friedhof")
	assert_not_null(_graveyard.map, "unendliche Karte")
	assert_eq(_graveyard.spawn_mode, DungeonDef.SpawnMode.HYBRID, "wie die Krypta")
	assert_eq(_graveyard.enemy_pool[0].enemy_id, "ghoul")
	for entry in _graveyard.enemy_pool:
		assert_true(entry.enemy_id in ["ghoul", "plague_ghoul"], entry.enemy_id)
	for wave in _graveyard.scripted_waves:
		for entry in wave.spawns:
			assert_eq(entry.enemy_id, "ghoul")


func test_the_warlock_unlocks_the_graveyard() -> void:
	var requirement := _graveyard.unlock_requirement
	assert_eq(requirement.kind, DungeonUnlockRequirement.Kind.BOSS_DEFEATED)
	assert_eq(requirement.boss_id, "warlock")


func test_the_graveyard_has_its_own_accent_color_and_the_ghoul_as_portrait() -> void:
	# Der Ghul ist Pixel-Art mit 150 px je Bild: Vergrößerung 3 (ganzzahlig, bleibt scharf).
	var crypt := load(CRYPT_PATH) as DungeonDef
	assert_gt(_graveyard.sort_order, crypt.sort_order)
	assert_ne(_graveyard.accent_color, crypt.accent_color)
	assert_eq(
		_graveyard.portrait_sprite.resource_path, "res://src/config/dungeon/ghoul_sprite.tres"
	)
	assert_false(_graveyard.portrait_sprite.smooth_filter)
	assert_eq(_graveyard.portrait_scale, 3.0)


func test_the_ghoul_left_the_crypt() -> void:
	var crypt := load(CRYPT_PATH) as DungeonDef
	for entry in crypt.enemy_pool:
		assert_ne(entry.enemy_id, "ghoul")


func test_the_ghoul_itself_drops_no_iron() -> void:
	var ghoul := load(GHOUL_PATH) as EnemyDef
	for drop in ghoul.drops:
		assert_false(drop.item_id.contains("iron"), drop.item_id)


func test_elites_chests_and_the_goblin_bring_iron_ore_and_very_rarely_iron_ingots() -> void:
	var loot := _graveyard.loot
	var tables: Array[LootTableDef] = [loot.elite_bonus_table, loot.treasure_goblin_table]
	tables.append_array(loot.bronze_chest_tables)
	tables.append_array(loot.silver_chest_tables)
	tables.append_array(loot.gold_chest_tables)
	var ore_tables := 0
	for table in tables:
		var entries: Array[LootEntryDef] = []
		entries.append_array(table.guaranteed)
		entries.append_array(table.independent)
		for entry in entries:
			if entry.item_id == "raw_ore_iron":
				ore_tables += 1
			if entry.item_id == "ingot_iron":
				assert_lte(entry.drop_chance_percent, 5.0, "Barren nur sehr selten")
				assert_false(table.guaranteed.has(entry), "Barren nie sicher")
	assert_eq(ore_tables, 5, "Elite, Goblin und alle drei Truhen")
	assert_lte(_ingot_chance(loot.elite_bonus_table), 1.0)


func _ingot_chance(table: LootTableDef) -> float:
	for entry in table.independent:
		if entry.item_id == "ingot_iron":
			return entry.drop_chance_percent
	return 0.0
