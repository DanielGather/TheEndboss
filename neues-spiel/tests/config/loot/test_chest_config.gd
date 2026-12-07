extends GutTest

# PRD_Beute_Fortschrittskette 8: Startwerte der Truhen (Drop, Stufen, Truhe im Feld, Öffnen) und die
# Inhalte in der Krypta. Eisenerz × 10 wie alle Eisenmengen seit 20.11.2026 (ein Eisenbarren kostet
# 10 Erz): Bronze 10 (5 %, ab Stufe 3), Silber 10–20 (25 %), Gold 20–40 (60 %). Die Prüfung der
# Config und der Verweise im Inhalt.

const CONFIG_PATH: String = "res://src/config/loot/chests.tres"
const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"
const CONTENT_PATH: String = "res://src/config/game_content.tres"

var _config: ChestConfig


func before_each() -> void:
	_config = load(CONFIG_PATH) as ChestConfig


func _quantities(entry: LootEntryDef) -> Array:
	return [entry.item_id, entry.quantity_min, entry.quantity_max]


func test_every_file_is_valid_and_the_content_uses_it() -> void:
	for loaded: Resource in ResourceScan.load_all_of_class("res://src/config", ChestConfig):
		assert_eq((loaded as ChestConfig).validate(), [] as Array[String])
	var content := load(CONTENT_PATH) as GameContent
	assert_eq(content.dungeon.chests.resource_path, CONFIG_PATH)
	assert_eq(content.validate(), [] as Array[String])


func test_the_drop_values_of_the_prd() -> void:
	assert_true(_config.enabled)
	assert_eq(_config.elite_chest_chance, 0.04)
	assert_eq(_config.max_elite_chests_per_run, 3)
	assert_eq(
		[_config.weight_bronze, _config.weight_silver, _config.weight_gold], [70.0, 25.0, 5.0]
	)
	assert_eq(_config.gold_shift_per_tier, 1.0)
	assert_eq(_config.pity_key, "chest_gold")
	assert_eq(_config.goblin_gold_chance, 0.15)


func test_the_field_values_of_the_prd() -> void:
	var pickup := _config.pickup
	assert_eq(pickup.texture.resource_path, "res://assets/items/schatztruhe_64.png")
	assert_eq(pickup.display_size_px, 44.0)
	assert_eq(pickup.collect_radius_px, 26.0)
	assert_true(pickup.ignores_pickup_bonuses)
	assert_eq(pickup.lifetime_s, 0.0, "Daniel, 19.11.2026: Truhen bleiben den ganzen Lauf liegen")
	assert_eq(pickup.blink_last_s, 5.0)
	assert_false(pickup.auto_collect_on_victory)
	assert_eq(pickup.glow_bronze, Color("cd7f32"))
	assert_eq(pickup.glow_silver, Color("c8d2dc"))
	assert_eq(pickup.glow_gold, Color("ffd34d"))
	assert_eq(pickup.glow_radius_px, 34.0)
	assert_eq(pickup.glow_pulse_period_ms, 1100.0)
	assert_true(pickup.gold_light_beam)
	assert_eq(pickup.collect_fly_s, 0.3)
	assert_eq(pickup.drop_text, "Truhe!")


func test_the_reveal_values_of_the_prd() -> void:
	var reveal := _config.reveal
	var original := (reveal.texture as AtlasTexture).atlas
	assert_eq(original.resource_path, "res://assets/items/schatztruhe.png", "das Original")
	assert_eq(reveal.shake_s, 0.5)
	assert_eq(reveal.delay_between_s, 0.3)
	assert_gt(reveal.gold_shake_s, reveal.shake_s, "Gold wackelt länger")


func test_the_crypt_bronze_chest() -> void:
	var tables := (load(CRYPT_PATH) as DungeonDef).loot.bronze_chest_tables
	var table := tables[0]
	assert_eq(_quantities(table.guaranteed[0]), ["ingot_copper", 3, 6])
	assert_eq(table.pick_count, 1)
	var weighted_ids: Array[String] = []
	for entry in table.weighted:
		weighted_ids.append(entry.item_id)
		assert_eq([entry.quantity_min, entry.quantity_max], [1, 3])
	# Knochenstaub gibt es nur noch beim Deathknight (PRD Item-Umschmieden 5.2).
	assert_eq(weighted_ids, ["glow_coal", "spirit_essence"] as Array[String])
	var iron := table.independent[0]
	assert_eq(_quantities(iron), ["raw_ore_iron", 10, 10])
	assert_eq([iron.drop_chance_percent, iron.min_tier], [5.0, 3])


func test_the_crypt_silver_chest() -> void:
	var table := (load(CRYPT_PATH) as DungeonDef).loot.silver_chest_tables[0]
	assert_eq(_quantities(table.guaranteed[0]), ["ingot_copper", 6, 10])
	assert_eq(table.pick_count, 2)
	var weighted_ids: Array[String] = []
	for entry in table.weighted:
		weighted_ids.append(entry.item_id)
		assert_eq([entry.quantity_min, entry.quantity_max], [2, 4])
	assert_eq(weighted_ids, ["glow_coal", "spirit_essence"] as Array[String])
	assert_eq(_quantities(table.independent[0]), ["raw_ore_iron", 10, 20])
	assert_eq(table.independent[0].drop_chance_percent, 25.0)


func test_the_crypt_gold_chest() -> void:
	var table := (load(CRYPT_PATH) as DungeonDef).loot.gold_chest_tables[0]
	var guaranteed: Array = []
	for entry in table.guaranteed:
		guaranteed.append(_quantities(entry))
	assert_eq(
		guaranteed,
		[
			["ingot_copper", 10, 16],
			["glow_coal", 2, 5],
			["spirit_essence", 2, 5],
		]
	)
	assert_eq(table.pick_count, 0)
	assert_eq(_quantities(table.independent[0]), ["raw_ore_iron", 20, 40])
	assert_eq(table.independent[0].drop_chance_percent, 60.0)


func test_every_crypt_chest_also_offers_consumables() -> void:
	# PRD_Verbrauchsgueter_Verbannen 8: Bronze und Silber 1 aus, Gold 2 aus (ohne Zurücklegen).
	var loot := (load(CRYPT_PATH) as DungeonDef).loot
	var expected := {
		ChestTier.Tier.BRONZE: [1, [45.0, 35.0, 20.0]],
		ChestTier.Tier.SILVER: [1, [40.0, 35.0, 25.0]],
		ChestTier.Tier.GOLD: [2, [35.0, 35.0, 30.0]],
	}
	for tier: ChestTier.Tier in expected:
		var table := loot.get_chest_tables(tier)[1]
		var weights: Array = []
		var ids: Array[String] = []
		for entry in table.weighted:
			weights.append(entry.weight)
			ids.append(entry.item_id)
		assert_eq([table.pick_count, weights], expected[tier], ChestTier.Tier.keys()[tier])
		assert_eq(ids, ["wuerfelmarke", "bannsiegel", "startfunke"] as Array[String])


func test_a_chance_above_one_or_bad_weights_are_reported() -> void:
	var config := ChestConfig.new()
	config.elite_chest_chance = 1.5
	config.weight_silver = -1.0
	config.max_elite_chests_per_run = -1

	var problems := config.validate()

	assert_has(problems, "elite_chest_chance muss zwischen 0.0 und 1.0 liegen (ist 1.5).")
	assert_has(problems, "weight_silver muss endlich und mindestens 0 sein (ist -1.0).")
	assert_has(problems, "max_elite_chests_per_run muss mindestens 0 sein (ist -1).")


func test_all_weights_zero_is_reported() -> void:
	var config := ChestConfig.new()
	config.weight_bronze = 0.0
	config.weight_silver = 0.0
	config.weight_gold = 0.0

	assert_has(
		config.validate(), "Mindestens ein Gewicht der Truhen-Stufen muss größer als 0 sein."
	)


func test_a_missing_pity_rule_is_reported_by_the_content() -> void:
	var content := (load(CONTENT_PATH) as GameContent).duplicate()
	content.dungeon = content.dungeon.duplicate() as DungeonContent
	content.dungeon.chests = _config.duplicate() as ChestConfig
	content.dungeon.chests.pity_key = "gibt_es_nicht"

	assert_has(content.validate(), 'dungeon: chests: pity_key "gibt_es_nicht" hat keine Regel.')


func test_no_dungeon_table_drops_bone_dust() -> void:
	# PRD Item-Umschmieden 5.2: Knochenstaub gibt es nur noch beim Deathknight.
	for path: String in [CRYPT_PATH, "res://src/config/dungeon/dungeons/graveyard.tres"]:
		var loot := (load(path) as DungeonDef).loot
		var tables: Array[LootTableDef] = [loot.treasure_goblin_table, loot.elite_bonus_table]
		for tier: ChestTier.Tier in [
			ChestTier.Tier.BRONZE, ChestTier.Tier.SILVER, ChestTier.Tier.GOLD
		]:
			tables.append_array(loot.get_chest_tables(tier))
		for table in tables:
			if table == null:
				continue
			for entry in table.guaranteed + table.independent + table.weighted:
				assert_ne(entry.item_id, "bone_dust", "%s: %s" % [path, table.resource_path])
