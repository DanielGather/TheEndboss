extends UiStateTestCase

# PRD_Beute_Fortschrittskette 4.5 und 6: Nach einem Boss-Sieg zieht `BossRunBooking` die
# Item-Auswahl wie bisher und würfelt danach mit demselben Zufall das Material des Bosses; das
# Material liegt sofort in Taschen und Lager. Das erste Eisenerz bringt den Einmal-Hinweis. Echte
# Configs des Warlocks (Kupferbarren 10–15, Glut 3–5) und des Seelenhirten (ohne Item-Beute).

const WARLOCK_PATH: String = "res://src/config/boss_encounter_config.tres"
const SOUL_SHEPHERD_PATH: String = "res://src/config/soul_shepherd_encounter_config.tres"


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))


func test_a_victory_books_the_material_of_the_boss() -> void:
	var warlock := load(WARLOCK_PATH) as BossEncounterConfig
	var ingots_before := GameState.save_data.holdings.count_of("ingot_copper")

	var victory_loot := BossRunBooking.book_victory_loot(warlock, 1, LootFixture.seeded(3))

	var ingots: int = victory_loot.material["ingot_copper"]
	assert_between(ingots, 10, 15)
	assert_between(victory_loot.material["glow_coal"], 3, 5)
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), ingots_before + ingots)


func test_the_item_offer_stays_as_it_was() -> void:
	var warlock := load(WARLOCK_PATH) as BossEncounterConfig

	var victory_loot := BossRunBooking.book_victory_loot(warlock, 1, LootFixture.seeded(3))

	var offer_alone := BossRunBooking.roll_loot_offer(warlock, 1, LootFixture.seeded(3))
	assert_eq(victory_loot.offer.offered_item_ids, offer_alone.offered_item_ids)


func test_a_boss_without_item_loot_still_gives_material() -> void:
	var soul_shepherd := load(SOUL_SHEPHERD_PATH) as BossEncounterConfig

	var victory_loot := BossRunBooking.book_victory_loot(soul_shepherd, 1, LootFixture.seeded(4))

	assert_null(victory_loot.offer)
	assert_between(victory_loot.material["spirit_essence"], 4, 6)


func test_the_first_iron_ore_from_a_boss_gives_the_hint() -> void:
	var encounter := BossEncounterConfig.new()
	encounter.material_loot = LootFixture.table([LootFixture.entry("raw_ore_iron", 0.0, 2, 2)])

	var first := BossRunBooking.book_victory_loot(encounter, 1, LootFixture.seeded(5))
	var second := BossRunBooking.book_victory_loot(encounter, 1, LootFixture.seeded(6))

	assert_eq(first.loot_hint, game_content.loot_feedback.first_iron_hint_text)
	assert_eq(second.loot_hint, "")
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_iron"), 4)


func test_a_boss_without_material_gives_none() -> void:
	var encounter := BossEncounterConfig.new()

	var victory_loot := BossRunBooking.book_victory_loot(encounter, 1, LootFixture.seeded(7))

	assert_eq(victory_loot.material, {} as Dictionary[String, int])
