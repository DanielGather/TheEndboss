extends UiStateTestCase

# Item-Umbau Teil 3, Etappe 7 (PRD Boss-Ressourcen und Unikate 7): Der Debug-Item-Geber hat die
# Zeile „Pech-Ausgleich der Unikate“; sie setzt den Zähler eines Unikats im Spielstand
# (`GameState.debug_set_loot_pity`), die übrigen Zähler bleiben. Auf 39 gesetzt bringt der nächste
# Sieg auf Stufe 4 das Unikat sicher.

const DebugItemGiverScene = preload("res://src/features/debug/debug_item_giver.tscn")
const WARLOCK_PATH: String = "res://src/config/boss_encounter_config.tres"
const BEARER: String = "unique_ember_bearer"


func _find_row(giver: DebugItemGiver) -> DebugUniquePityRow:
	for child in giver.get_children():
		if child is DebugUniquePityRow:
			return child as DebugUniquePityRow
	return null


func _start() -> void:
	var save_data := SaveData.create_new(game_content)
	var misses: Dictionary[String, int] = {"chest_gold": 4}
	start_game_with(
		save_data.with_meta_progression(save_data.meta_progression.with_loot_pity(misses))
	)


func test_the_row_sets_the_counter_and_the_next_win_finds_the_unique() -> void:
	_start()
	var row := _find_row(add_child_autofree(DebugItemGiverScene.instantiate()) as DebugItemGiver)
	assert_not_null(row)

	var outcome := row.set_misses(BEARER, 39)

	assert_true(outcome.is_ok, outcome.message)
	var loot_pity := GameState.get_meta_progression().loot_pity
	assert_eq(loot_pity.get(BEARER, 0), 39)
	assert_eq(loot_pity.get("chest_gold", 0), 4, "die übrigen Zähler bleiben")
	var victory_loot := BossRunBooking.book_victory_loot(
		load(WARLOCK_PATH) as BossEncounterConfig, 4, LootFixture.seeded(2)
	)
	assert_eq(victory_loot.unique_drops.size(), 1)


func test_an_unknown_key_is_refused() -> void:
	_start()

	var outcome := GameState.debug_set_loot_pity("no_such_rule", 3)

	assert_eq(outcome.code, ErrorCodes.LOOT_UNKNOWN_PITY_KEY)
