extends GutTest

# PRD_Beute_Fortschrittskette 7 und 12: Startwerte des Schatz-Goblins (Erscheinen, Flucht, Stärke,
# Spritzer, Sprites) und sein Jackpot in der Krypta; Eisenerz seit 20.11.2026 × 10 (ein Eisenbarren
# kostet 10 Erz). Die Prüfung der Config und der Verweise im Inhalt.

const CONFIG_PATH: String = "res://src/config/dungeon/treasure_goblin.tres"
const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"

var _config: TreasureGoblinConfig


func before_each() -> void:
	_config = load(CONFIG_PATH) as TreasureGoblinConfig


func test_every_file_is_valid_and_the_content_uses_it() -> void:
	for loaded: Resource in ResourceScan.load_all_of_class(
		"res://src/config", TreasureGoblinConfig
	):
		assert_eq((loaded as TreasureGoblinConfig).validate(), [] as Array[String])
	var content := load("res://src/config/game_content.tres") as GameContent
	assert_eq(content.dungeon.treasure_goblin.resource_path, CONFIG_PATH)


func test_the_spawn_values_of_the_prd() -> void:
	assert_true(_config.enabled)
	assert_eq(_config.min_tier, 1)
	assert_eq(_config.first_check_s, 60.0)
	assert_eq(_config.check_interval_s, 30.0)
	assert_eq(_config.spawn_chance, 0.05)
	assert_eq(_config.no_spawn_last_s, 20.0)
	assert_eq(_config.max_per_run, 1)
	assert_eq(_config.endless_window_s, 300.0)
	assert_eq(_config.first_goblin_guaranteed_run, 2)
	assert_eq(_config.pity_key, "schatz_goblin_spawn")


func test_the_goblin_values_of_the_prd() -> void:
	var goblin := _config.goblin
	assert_eq(goblin.id, "treasure_goblin")
	assert_eq(goblin.display_name, "Schatz-Goblin")
	assert_eq(goblin.move_speed_px, 330.0)
	assert_eq(goblin.taunt_s, 0.8)
	assert_eq(goblin.lifetime_s, 15.0)
	assert_eq(goblin.escape_duration_s, 1.0)
	assert_eq(goblin.retarget_interval_s, 1.2)
	assert_eq(goblin.edge_margin_px, 80.0)
	assert_eq(goblin.target_jitter_px, 120.0)
	assert_eq(goblin.hp_reference_enemy_id, "skeleton_melee")
	assert_eq(goblin.hp_factor, 10.0, "Daniel, 20.11.2026: 25 war zu viel")
	assert_eq(goblin.xp_factor, 3.0)
	assert_eq(goblin.spill_every_hp_fraction, 0.2)
	assert_eq(goblin.drops.size(), 0, "Beute nur über Spritzer und Jackpot")


func test_the_sprites_are_the_three_golden_sheets() -> void:
	# PRD 12: walk 8 Bilder 10 fps Schleife, idle 6 Bilder 8 fps Schleife, death 4 Bilder 10 fps.
	var sprite := _config.goblin.sprite
	assert_eq(sprite.walk.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq([sprite.walk.fps, sprite.walk.loop], [10.0, true])
	assert_eq(sprite.idle.frames, [1, 2, 3, 4, 5, 6] as Array[int])
	assert_eq([sprite.idle.fps, sprite.idle.loop], [8.0, true])
	assert_eq(sprite.death.frames, [1, 2, 3, 4] as Array[int])
	assert_eq([sprite.death.fps, sprite.death.loop], [10.0, false])
	assert_eq(
		sprite.walk.sheet.resource_path, "res://assets/enemies/loot_goblin/loot_goblin_walk.png"
	)


func test_a_spill_is_one_copper_ingot() -> void:
	var spill := _config.spill_table
	assert_eq(spill.guaranteed.size(), 1)
	assert_eq(spill.guaranteed[0].item_id, "ingot_copper")
	assert_eq([spill.guaranteed[0].quantity_min, spill.guaranteed[0].quantity_max], [1, 1])


func test_the_jackpot_of_the_crypt() -> void:
	var jackpot := (load(CRYPT_PATH) as DungeonDef).loot.treasure_goblin_table
	assert_eq(jackpot.guaranteed[0].item_id, "ingot_copper")
	assert_eq([jackpot.guaranteed[0].quantity_min, jackpot.guaranteed[0].quantity_max], [15, 25])
	var expected := {
		"glow_coal": [60.0, 3, 6],
		"spirit_essence": [60.0, 2, 4],
		"bone_dust": [60.0, 4, 8],
		"raw_ore_iron": [50.0, 20, 40],
	}
	assert_eq(jackpot.independent.size(), expected.size())
	for entry in jackpot.independent:
		assert_eq(
			[entry.drop_chance_percent, entry.quantity_min, entry.quantity_max],
			expected[entry.item_id],
			entry.item_id
		)


func test_the_content_needs_the_goblin_and_its_reference_enemy() -> void:
	var content := DungeonContentFixture.build_content()
	# Kopien: Die geladene .tres ist geteilt und darf sich nie ändern.
	var goblin := content.treasure_goblin.duplicate() as TreasureGoblinConfig
	goblin.goblin = goblin.goblin.duplicate() as TreasureGoblinDef
	goblin.goblin.hp_reference_enemy_id = "no_such_enemy"
	content.treasure_goblin = goblin
	assert_has(
		content.validate(),
		'treasure_goblin: hp_reference_enemy_id "no_such_enemy" ist kein Gegner.'
	)

	content.treasure_goblin = null
	assert_has(content.validate(), "treasure_goblin fehlt.")


func test_the_planned_end_of_a_run_comes_from_its_end_condition() -> void:
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 300.0
	assert_eq(timer.get_planned_end_sec(), 300.0)
	assert_eq(PlayerDeathEndCondition.new().get_planned_end_sec(), INF)
