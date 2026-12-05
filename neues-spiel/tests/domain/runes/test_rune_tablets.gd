extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): die Runentafel. Lesen verrät ein
# zufälliges unbekanntes Wort und verbraucht die Tafel (`RuneTabletRead`, fester Seed); sind alle
# Wörter bekannt, bleibt sie (RUNE_TABLET_NOTHING_TO_REVEAL). Eine Gold-Truhe hat mit 5 % eine
# (`RuneTabletDrop`), der erste Sieg über den Archivar gibt sicher eine (`RuneTabletGrant`).
# Erwartete Werte aus der Config.

const STAFF: String = "word-staff"
const SEED: int = 41
const CHEST_ROLLS: int = 20000

var _content: GameContent
var _tablet: RuneTabletConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_tablet = _content.runes.words.tablet


func _rng(rng_seed: int = SEED) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _with_tablets(count: int) -> SaveData:
	return SaveFixture.with_materials(
		SaveData.create_new(_content), {_tablet.item_id: count} as Dictionary[String, int], _content
	)


func _with_win(save_data: SaveData, boss_id: String, cleared_tier: int = 1) -> SaveData:
	var records := save_data.boss_records.duplicate()
	records[boss_id] = BossRecord.create(1, 1, 60000, 1, "0.1.8", cleared_tier)
	return save_data.with_boss_records(records)


func test_reading_reveals_the_unknown_word_of_the_seed_and_uses_up_the_tablet() -> void:
	var start := _with_tablets(2)
	var words := _content.runes.words.words
	var expected := words[_rng().randi_range(0, words.size() - 1)]

	var read := RuneTabletRead.plan(start, _content, _rng())

	assert_true(read.is_ok, read.message)
	assert_eq((read as RuneTabletRead).word, expected)
	var after := (read as RuneTabletRead).apply(start)
	assert_eq(after.holdings.count_of(_tablet.item_id), 1)
	assert_eq(after.meta_progression.known_rune_word_ids, PackedStringArray([String(expected.id)]))
	assert_string_contains((read as RuneTabletRead).describe(_content), expected.display_name)


func test_reading_never_reveals_a_known_word_and_stops_when_all_are_known() -> void:
	var words := _content.runes.words.words
	var save_data := _with_tablets(words.size() + 1)
	var rng := _rng()
	for _index in words.size():
		var read := RuneTabletRead.plan(save_data, _content, rng)
		assert_true(read.is_ok, read.message)
		save_data = (read as RuneTabletRead).apply(save_data)
	assert_eq(save_data.meta_progression.known_rune_word_ids.size(), words.size(), "jedes Wort")

	var last := RuneTabletRead.plan(save_data, _content, rng)

	assert_eq(last.code, ErrorCodes.RUNE_TABLET_NOTHING_TO_REVEAL)
	assert_eq(save_data.holdings.count_of(_tablet.item_id), 1, "die letzte Tafel bleibt")


func test_reading_without_a_tablet_is_rejected() -> void:
	var read := RuneTabletRead.plan(SaveData.create_new(_content), _content, _rng())

	assert_eq(read.code, ErrorCodes.RUNE_NOT_OWNED)


func test_a_gold_chest_has_a_tablet_at_the_chance_of_the_config() -> void:
	var rng := _rng()
	var hits := 0
	for _index in CHEST_ROLLS:
		if RuneTabletDrop.rolls_chest(ChestTier.Tier.GOLD, _tablet, true, rng):
			hits += 1

	assert_almost_eq(float(hits) / CHEST_ROLLS, _tablet.gold_chest_chance, 0.01)
	assert_eq(_tablet.gold_chest_chance, 0.05)


func test_only_gold_chests_and_only_with_an_unknown_word_have_tablets() -> void:
	var rng := _rng()
	for _index in 2000:
		assert_false(RuneTabletDrop.rolls_chest(ChestTier.Tier.SILVER, _tablet, true, rng))
		assert_false(RuneTabletDrop.rolls_chest(ChestTier.Tier.BRONZE, _tablet, true, rng))
		assert_false(RuneTabletDrop.rolls_chest(ChestTier.Tier.GOLD, _tablet, false, rng))


func test_every_chest_roll_uses_exactly_one_random_value() -> void:
	var rng := _rng()
	var reference := _rng()
	RuneTabletDrop.rolls_chest(ChestTier.Tier.SILVER, _tablet, false, rng)
	reference.randf()

	assert_eq(rng.randf(), reference.randf())


func test_the_first_victory_over_the_archivist_gives_one_tablet() -> void:
	var start := _with_win(SaveData.create_new(_content), "archivist")

	var grant := RuneTabletGrant.grant(start, _content)

	assert_eq(grant.granted_count, 1)
	assert_eq(grant.save_data.holdings.count_of(_tablet.item_id), 1)
	assert_true(grant.find_owed(grant.save_data, _content).is_empty(), "nur einmal")
	assert_eq(RuneTabletGrant.grant(grant.save_data, _content).granted_count, 0)
	assert_false(grant.describe(_content).is_empty())


func test_no_tablet_without_a_victory_or_from_other_bosses() -> void:
	var start := _with_win(SaveData.create_new(_content), "deathknight")
	start = _with_win(start, "archivist", 0)

	var grant := RuneTabletGrant.grant(start, _content)

	assert_eq(grant.granted_count, 0)
	assert_same(grant.save_data, start)


func test_a_tablet_from_a_chest_does_not_replace_the_one_of_the_archivist() -> void:
	var start := _with_win(_with_tablets(1), "archivist")

	var grant := RuneTabletGrant.grant(start, _content)

	assert_eq(grant.save_data.holdings.count_of(_tablet.item_id), 2)


func test_without_room_the_tablet_waits() -> void:
	var full := SaveFixture.with_no_room(SaveData.create_new(_content), _content)
	var start := _with_win(full, "archivist")

	var grant := RuneTabletGrant.grant(start, _content)

	assert_eq(grant.granted_count, 0)
	assert_eq(grant.waiting_count, 1)
	assert_eq(
		RuneTabletGrant.find_owed(grant.save_data, _content), PackedStringArray(["archivist"])
	)
