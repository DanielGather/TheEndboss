extends UiStateTestCase

# Item-Umbau Teil 3, Etappe 7 (PRD Boss-Ressourcen und Unikate 5.5): Nach einem Sieg auf Stufe 4
# würfelt `BossRunBooking.book_victory_loot` zusätzlich zur Auswahl (nach Material, Rune und
# Schwarzglut) das Unikat des Bosses. Der Fund liegt sofort im Lager (bei vollem Lager wartet er),
# gilt als gefunden (`unique_<id>`), und der Zähler des Pech-Ausgleichs steht im Spielstand. Echte
# Configs: 2 % je Sieg, nach 39 Siegen ohne Fund ist der 40. garantiert.

const WARLOCK_PATH: String = "res://src/config/boss_encounter_config.tres"
const DEATHKNIGHT_PATH: String = "res://src/config/deathknight_encounter_config.tres"
const BEARER: String = "unique_ember_bearer"
const GLOVES: String = "unique_splinter_gloves"
const GUARANTEE_AFTER: int = 39

var warlock: BossEncounterConfig


func before_each() -> void:
	super.before_each()
	warlock = load(WARLOCK_PATH) as BossEncounterConfig


func _start_with_pity(misses: Dictionary[String, int]) -> void:
	var save_data := SaveData.create_new(game_content)
	start_game_with(
		save_data.with_meta_progression(save_data.meta_progression.with_loot_pity(misses))
	)


func _misses(rule_key: String) -> int:
	return GameState.get_meta_progression().loot_pity.get(rule_key, 0)


func test_a_due_find_lies_in_the_storage_and_counts_as_found() -> void:
	_start_with_pity({BEARER: GUARANTEE_AFTER, "crypt_iron_elite": 7})

	var victory_loot := BossRunBooking.book_victory_loot(warlock, 4, LootFixture.seeded(3))

	assert_eq(victory_loot.unique_drops.size(), 1)
	assert_eq(victory_loot.unique_drops[0].item_id, BEARER)
	assert_eq(GameState.save_data.holdings.count_of(BEARER), 1)
	assert_eq(_misses(BEARER), 0, "ein Fund setzt auf 0")
	assert_eq(_misses("crypt_iron_elite"), 7, "der Zähler des Dungeons bleibt")
	assert_true(GameState.get_meta_progression().found_item_ids.has(FoundItems.unique_key(BEARER)))


func test_the_find_comes_on_top_of_the_normal_loot() -> void:
	_start_with_pity({BEARER: GUARANTEE_AFTER})

	var victory_loot := BossRunBooking.book_victory_loot(warlock, 4, LootFixture.seeded(3))

	var offer_alone := BossRunBooking.roll_loot_offer(warlock, 4, LootFixture.seeded(3))
	assert_eq(victory_loot.offer.offered_item_ids, offer_alone.offered_item_ids)
	assert_eq(victory_loot.material.get("black_ember", 0), 2)


func test_the_bonus_of_the_conditions_raises_the_material_but_not_the_black_ember() -> void:
	_start_with_pity({})
	var plain_total := 0
	var raised_total := 0
	for run in 30:
		var plain := BossRunBooking.book_victory_loot(warlock, 4, LootFixture.seeded(run))
		var raised := BossRunBooking.book_victory_loot(warlock, 4, LootFixture.seeded(run), 2.0)
		for entry in warlock.material_loot.guaranteed:
			plain_total += plain.material.get(entry.item_id, 0)
			raised_total += raised.material.get(entry.item_id, 0)
		assert_eq(raised.material.get("black_ember", 0), plain.material.get("black_ember", 0))

	assert_gt(plain_total, 0)
	assert_almost_eq(float(raised_total) / plain_total, 2.0, 0.25)


func test_tiers_one_to_three_neither_find_nor_count() -> void:
	_start_with_pity({BEARER: GUARANTEE_AFTER})
	for tier: int in [1, 2, 3]:
		var victory_loot := BossRunBooking.book_victory_loot(warlock, tier, LootFixture.seeded(5))

		assert_eq(victory_loot.unique_drops.size(), 0, "Stufe %d" % tier)
	assert_eq(_misses(BEARER), GUARANTEE_AFTER)
	assert_eq(GameState.save_data.holdings.count_of(BEARER), 0)


func test_the_counter_climbs_and_the_fortieth_win_at_the_latest_finds_it() -> void:
	_start_with_pity({})
	var expected := 0
	var first_find := 0
	for win in 60:
		var victory_loot := BossRunBooking.book_victory_loot(
			warlock, 4, LootFixture.seeded(1000 + win)
		)
		var found := not victory_loot.unique_drops.is_empty()
		expected = 0 if found else expected + 1
		assert_eq(_misses(BEARER), expected, "Sieg %d" % (win + 1))
		if found and first_find == 0:
			first_find = win + 1

	assert_between(first_find, 1, GUARANTEE_AFTER + 1)


func test_the_deathknight_gives_the_gloves_and_leaves_the_bearer_counter() -> void:
	_start_with_pity({BEARER: 12, GLOVES: GUARANTEE_AFTER})
	var deathknight := load(DEATHKNIGHT_PATH) as BossEncounterConfig

	var victory_loot := BossRunBooking.book_victory_loot(deathknight, 4, LootFixture.seeded(3))

	assert_eq(victory_loot.unique_drops[0].item_id, GLOVES)
	assert_eq(_misses(GLOVES), 0)
	assert_eq(_misses(BEARER), 12)


func test_the_counter_survives_saving_and_loading() -> void:
	_start_with_pity({BEARER: 20})
	BossRunBooking.book_victory_loot(warlock, 4, LootFixture.seeded(1))
	var after_win := _misses(BEARER)
	var document: Variant = SaveFixture.through_json(repository.saved_documents.back())

	var loaded := SaveData.from_dict(document, game_content)

	assert_true(loaded.is_ok, loaded.message)
	var loot_pity := (loaded as LoadedSave).save_data.meta_progression.loot_pity
	assert_eq(loot_pity.get(BEARER, -1), after_win)
	assert_true(after_win in [0, 21], str(after_win))


func test_with_a_full_storage_the_find_waits() -> void:
	var save_data := _with_full_storage(SaveData.create_new(game_content))
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_loot_pity({BEARER: GUARANTEE_AFTER})
		)
	)

	BossRunBooking.book_victory_loot(warlock, 4, LootFixture.seeded(3))

	var pending := GameState.get_meta_progression().gear.pending
	assert_eq(pending.size(), 1)
	assert_eq(pending[0].item_id, BEARER)
	assert_true(
		GameState.get_meta_progression().found_item_ids.has(FoundItems.unique_key(BEARER)),
		"auch wartend gefunden"
	)


## Das Lager ganz voll: erst Brustteile, dann Ringe in jede Lücke.
func _with_full_storage(save_data: SaveData) -> SaveData:
	var holdings := save_data.holdings
	var filler_index := 0
	for filler_id: String in ["gear_chest", "gear_ring"]:
		while true:
			var addition := holdings.add_equipment_to_storage(
				filler_id, "filler-%d" % filler_index, ErrorCodes.GRID_NO_SPACE, "", game_content
			)
			if not addition.is_ok:
				break
			holdings = (addition as HoldingsAddition).holdings
			filler_index += 1
	return save_data.with_holdings(holdings)
