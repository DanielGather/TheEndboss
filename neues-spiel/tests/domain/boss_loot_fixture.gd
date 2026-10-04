class_name BossLootFixture
extends RefCounted
## Test-Hilfe für die Boss-Beute-Tests: kurze Konstruktoren für Beuteteile und Tabellen sowie ein
## Zufallsgenerator mit festem Seed (Würfe nur mit übergebenem `RandomNumberGenerator`, Tests mit
## festem Seed).


static func drop(item_id: String, drop_chance: float) -> BossLootDrop:
	var loot_drop := BossLootDrop.new()
	loot_drop.item_id = item_id
	loot_drop.drop_chance = drop_chance
	return loot_drop


static func table(drops: Array[BossLootDrop], offered_item_count: int = 2) -> BossLootTable:
	var loot_table := BossLootTable.new()
	loot_table.boss_id = "test_boss"
	loot_table.offered_item_count = offered_item_count
	loot_table.drops = drops
	return loot_table


static func seeded_rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
