extends GutTest

# Item-Umbau Teil 2, Etappe 1 (PRD Item-Umschmieden 4.4): Essenzen fallen in Krypta und Friedhof.
# Elite 10 %, Truhen 1 bis 2 (Bronze 1, Silber 1–2, Gold 2), Schatz-Goblin 2; je Fund die beste
# Essenz, die die Stufe erlaubt, mit halber Chance, sonst die darunter. Die Erwartungen stehen von
# Hand aus der Tabelle 4.4: Krypta Klein ab 1, Mittel ab 3, Groß ab 6; Friedhof Groß ab 1,
# Prächtig ab 3, Überragend ab 6, Glorreich ab 10. Wo die Tabelle für die Stufe darunter „–“ hat
# (Krypta und Friedhof Stufe 1–2), fällt nur die beste (Entscheidung in NOTES.md).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const ROLLS: int = 4000
const ESSENCE_IDS: Array[String] = [
	"essence_small",
	"essence_medium",
	"essence_large",
	"essence_splendid",
	"essence_superior",
	"essence_glorious",
]

## Dungeon → Stufe → die erwarteten Essenzen [beste, die darunter] (eine allein: nur sie).
const EXPECTED: Dictionary = {
	"crypt":
	{
		1: ["essence_small"],
		2: ["essence_small"],
		3: ["essence_medium", "essence_small"],
		5: ["essence_medium", "essence_small"],
		6: ["essence_large", "essence_medium"],
		10: ["essence_large", "essence_medium"],
	},
	"graveyard":
	{
		1: ["essence_large"],
		2: ["essence_large"],
		3: ["essence_splendid", "essence_large"],
		5: ["essence_splendid", "essence_large"],
		6: ["essence_superior", "essence_splendid"],
		9: ["essence_superior", "essence_splendid"],
		10: ["essence_glorious", "essence_superior"],
		15: ["essence_glorious", "essence_superior"],
	},
}

var _content: GameContent = null


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _loot(dungeon_id: String) -> DungeonLootConfig:
	for dungeon_def in _content.dungeon.dungeons:
		if dungeon_def.id == dungeon_id:
			return dungeon_def.loot
	return null


## Essenz → Menge in einem Wurf aller Tabellen.
func _essences_of(tables: Array[LootTableDef], tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var found := {}
	for table in tables:
		var pity := PityState.create(_content.dungeon.pity_rules)
		for rolled in LootRoller.roll(table, tier, 1.0, pity, rng):
			if ESSENCE_IDS.has(rolled.item_id):
				found[rolled.item_id] = found.get(rolled.item_id, 0) + rolled.quantity
	return found


## Prüft über viele Würfe: nur die erwarteten Essenzen, bei zweien etwa halb und halb, und gibt
## zurück, wie oft überhaupt eine fiel. Jeder Treffer muss genau eine Art in `quantities` sein.
func _check_kinds(
	tables: Array[LootTableDef], dungeon_id: String, tier: int, quantities: Array, seed_value: int
) -> int:
	var expected: Array = EXPECTED[dungeon_id][tier]
	var rng := LootFixture.seeded(seed_value)
	var counts := {}
	var hits := 0
	for attempt in ROLLS:
		var found := _essences_of(tables, tier, rng)
		if found.is_empty():
			continue
		hits += 1
		assert_eq(found.size(), 1, "%s Stufe %d: eine Art je Fund" % [dungeon_id, tier])
		var essence_id: String = found.keys()[0]
		assert_has(expected, essence_id, "%s Stufe %d" % [dungeon_id, tier])
		assert_has(quantities, found[essence_id], "%s Stufe %d: Menge" % [dungeon_id, tier])
		counts[essence_id] = counts.get(essence_id, 0) + 1
	if expected.size() == 2 and hits > 0:
		var best_share := float(counts.get(expected[0], 0)) / hits
		assert_between(best_share, 0.4, 0.6, "%s Stufe %d: halbe Chance" % [dungeon_id, tier])
	return hits


func test_an_elite_drops_an_essence_one_time_in_ten() -> void:
	var seed_value := 100
	for dungeon_id: String in EXPECTED:
		for tier: int in EXPECTED[dungeon_id]:
			seed_value += 1
			var elite: Array[LootTableDef] = [_loot(dungeon_id).elite_bonus_table]
			var hits := _check_kinds(elite, dungeon_id, tier, [1], seed_value)
			assert_between(
				float(hits) / ROLLS, 0.085, 0.115, "%s Stufe %d: 10 %%" % [dungeon_id, tier]
			)


func test_every_chest_holds_one_or_two_essences_of_one_kind() -> void:
	var quantities_by_chest := {
		ChestTier.Tier.BRONZE: [1], ChestTier.Tier.SILVER: [1, 2], ChestTier.Tier.GOLD: [2]
	}
	var seed_value := 200
	for dungeon_id: String in EXPECTED:
		for chest_tier: ChestTier.Tier in quantities_by_chest:
			for tier: int in EXPECTED[dungeon_id]:
				seed_value += 1
				var tables := _loot(dungeon_id).get_chest_tables(chest_tier)
				var quantities: Array = quantities_by_chest[chest_tier]
				var hits := _check_kinds(tables, dungeon_id, tier, quantities, seed_value)
				assert_eq(hits, ROLLS, "%s Stufe %d: jede Truhe" % [dungeon_id, tier])


func test_the_silver_chest_gives_one_and_two_essences() -> void:
	var rng := LootFixture.seeded(300)
	var seen := {}
	for attempt in 400:
		var found := _essences_of(_loot("crypt").get_chest_tables(ChestTier.Tier.SILVER), 1, rng)
		seen[found["essence_small"]] = true
	assert_eq(seen.size(), 2, "1 und 2 kommen beide vor")


func test_a_treasure_goblin_drops_two_essences_of_one_kind() -> void:
	var seed_value := 400
	for dungeon_id: String in EXPECTED:
		for tier: int in EXPECTED[dungeon_id]:
			seed_value += 1
			var goblin: Array[LootTableDef] = [_loot(dungeon_id).treasure_goblin_table]
			var hits := _check_kinds(goblin, dungeon_id, tier, [2], seed_value)
			assert_eq(hits, ROLLS, "%s Stufe %d: immer" % [dungeon_id, tier])


func test_the_rolls_are_the_same_with_the_same_seed() -> void:
	var table := _loot("graveyard").elite_bonus_table
	var pity := PityState.create(_content.dungeon.pity_rules)
	var first := LootRoller.roll(table, 10, 1.0, pity, LootFixture.seeded(7))
	var second := LootRoller.roll(table, 10, 1.0, pity, LootFixture.seeded(7))

	assert_eq(LootFixture.item_ids_of(first), LootFixture.item_ids_of(second))
