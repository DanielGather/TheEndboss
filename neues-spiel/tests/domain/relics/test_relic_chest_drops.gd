extends GutTest

# PRD_Sockel_Praegen 9 und 12, Etappe 6: Bronze gibt keine Relikte, Silber mit 35 % eins aus dem
# seltenen Pool, Gold immer eins (70 % selten, 30 % Gold-Pool), statistisch mit festem Seed ±2 %.
# Gefundene Relikte werden beim Buchen mit Wurf aus der Beute genommen.

const DROPS_PATH: String = "res://src/config/relics/relic_drops.tres"
const ROLLS: int = 20000

var _drops: RelicDropConfig
var _catalog: RelicCatalog


func before_each() -> void:
	_drops = load(DROPS_PATH) as RelicDropConfig
	_catalog = load("res://src/config/relics/relic_catalog.tres") as RelicCatalog


func _count(tier: ChestTier.Tier) -> Dictionary[String, int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts: Dictionary[String, int] = {}
	for roll in ROLLS:
		var relic_id := ChestRoller.roll_relic(tier, _drops, rng)
		counts[relic_id] = counts.get(relic_id, 0) + 1
	return counts


func test_the_config_of_the_prd() -> void:
	assert_eq(
		[_drops.bronze_chance, _drops.silver_chance, _drops.gold_chance, _drops.gold_pool_share],
		[0.0, 0.35, 1.0, 0.3]
	)
	assert_eq(_drops.validate(), [] as Array[String])
	var content := load("res://src/config/game_content.tres") as GameContent
	assert_eq(content.dungeon.chests.relics.resource_path, DROPS_PATH)


func test_bronze_gives_none_and_silver_one_in_three() -> void:
	assert_eq(_count(ChestTier.Tier.BRONZE), {"": ROLLS} as Dictionary[String, int])
	var silver := _count(ChestTier.Tier.SILVER)
	assert_almost_eq(1.0 - float(silver[""]) / ROLLS, 0.35, 0.02)
	assert_false(silver.has("seherauge"), "Silber nur aus dem seltenen Pool")


func test_gold_always_gives_one_with_thirty_percent_from_the_gold_pool() -> void:
	var gold := _count(ChestTier.Tier.GOLD)

	assert_false(gold.has(""), "immer eins")
	var from_gold_pool := 0
	for entry in _drops.gold_pool.weighted:
		from_gold_pool += gold.get(entry.item_id, 0)
	assert_almost_eq(float(from_gold_pool) / ROLLS, 0.3, 0.02)


func test_found_relics_are_taken_from_the_loot_with_their_rolls() -> void:
	var loot: Dictionary[String, int] = {"ingot_copper": 5, "glutsplitter": 2, "seherauge": 1}
	var rng := RandomNumberGenerator.new()
	rng.seed = 2

	var found := RelicGrant.split_off(loot, _catalog, rng)

	assert_eq(loot, {"ingot_copper": 5} as Dictionary[String, int])
	assert_eq(found.size(), 3)
	assert_eq(found[0].rolls_t.size(), 1)
	assert_between(found[0].rolls_t[0], 0.0, 1.0)
	assert_eq(found[2].rolls_t.size(), 0, "Seherauge hat keinen Wurf")
