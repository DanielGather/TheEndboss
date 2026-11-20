extends GutTest

# PRD_Verbrauchsgueter_Verbannen 5: Verbannen entfernt eine Karte für den Rest des Laufs. Nur diese
# Karte wird ersetzt (ohne Duplikat zu den übrigen), der Zähler sinkt, bei 0 geht es nicht.
# Verschmelzung und Ersatzkarten sind laut Config nicht verbannbar. Verbanntes wird nie wieder
# gezogen. Ist nichts mehr ziehbar, kommt eine Ersatzkarte. Würfelmarken erhöhen die Rerolls.

var _pool: UpgradePoolConfig


func before_each() -> void:
	_pool = UpgradePoolConfig.new()
	_pool.choices_per_level_up = 3


func _commons(count: int) -> Array[AbilityUpgradeOption]:
	var options: Array[AbilityUpgradeOption] = []
	for index in count:
		options.append(UpgradeRollFixture.option("common_%d" % index))
	return options


func _state(options: Array[AbilityUpgradeOption], banishes: int) -> RunUpgradeState:
	var state := UpgradeRollFixture.state_for(options)
	state.extra_banishes = banishes
	return state


func test_only_the_banished_card_is_replaced_without_duplicates() -> void:
	var options := _commons(6)
	var state := _state(options, 1)
	var rng := UpgradeRollFixture.seeded(2)
	var cards := UpgradeRoller.roll(state, options, _pool, rng)
	var banished_id := cards[1].id

	var replaced := UpgradeRoller.replace_card(cards, 1, state, options, _pool, rng)

	assert_eq(replaced.size(), 3)
	assert_eq([replaced[0], replaced[2]], [cards[0], cards[2]], "die anderen bleiben")
	assert_ne(replaced[1].id, banished_id)
	assert_does_not_have([cards[0].id, cards[2].id], replaced[1].id)
	assert_true(state.is_banished(banished_id))
	assert_eq(UpgradeRoller.get_banishes_left(state, _pool), 0)


func test_a_banished_upgrade_is_never_drawn_again() -> void:
	var options := _commons(4)
	var state := _state(options, 1)
	var rng := UpgradeRollFixture.seeded(3)
	var cards := UpgradeRoller.roll(state, options, _pool, rng)
	var banished_id := cards[0].id
	UpgradeRoller.replace_card(cards, 0, state, options, _pool, rng)

	for level_up in 30:
		var drawn := UpgradeRollFixture.ids_of(UpgradeRoller.roll(state, options, _pool, rng))
		assert_does_not_have(drawn, banished_id)


func test_without_banishes_nothing_happens() -> void:
	var options := _commons(5)
	var state := _state(options, 0)
	var rng := UpgradeRollFixture.seeded(1)
	var cards := UpgradeRoller.roll(state, options, _pool, rng)

	assert_false(UpgradeRoller.can_banish(cards[0], state, _pool))
	assert_eq(UpgradeRoller.replace_card(cards, 0, state, options, _pool, rng), cards)


func test_fusions_and_fillers_follow_the_config() -> void:
	var fusion := UpgradeRollFixture.fusion("firestorm", PackedStringArray(["a", "b"]))
	var filler := UpgradeRollFixture.option("filler_heal")
	_pool.filler_upgrade_ids = PackedStringArray(["filler_heal"])
	var state := _state([fusion, filler] as Array[AbilityUpgradeOption], 2)

	assert_false(UpgradeRoller.can_banish(fusion, state, _pool))
	assert_false(UpgradeRoller.can_banish(filler, state, _pool))
	_pool.fusion_banishable = true
	_pool.filler_banishable = true
	assert_true(UpgradeRoller.can_banish(fusion, state, _pool))
	assert_true(UpgradeRoller.can_banish(filler, state, _pool))


func test_when_nothing_is_left_a_filler_takes_the_place() -> void:
	var options := _commons(3)
	var filler := UpgradeRollFixture.option("filler_heal")
	options.append(filler)
	_pool.filler_upgrade_ids = PackedStringArray(["filler_heal"])
	var state := _state(options, 1)
	var rng := UpgradeRollFixture.seeded(1)
	var cards := UpgradeRoller.roll(state, options, _pool, rng)

	var replaced := UpgradeRoller.replace_card(cards, 2, state, options, _pool, rng)

	assert_eq(replaced[2].id, "filler_heal")


func test_the_base_and_extra_banishes_add_up() -> void:
	_pool.base_banishes_per_run = 1
	var state := _state(_commons(1), 2)

	assert_eq(UpgradeRoller.get_banishes_left(state, _pool), 3)


func test_extra_rerolls_raise_the_limit() -> void:
	_pool.rerolls_per_run = 0
	var options := _commons(6)
	var state := UpgradeRollFixture.state_for(options)
	var rng := UpgradeRollFixture.seeded(1)
	UpgradeRoller.roll(state, options, _pool, rng)
	assert_eq(UpgradeRoller.reroll(state, options, _pool, rng).size(), 0, "ohne Versuche")

	state.extra_rerolls = 1

	assert_eq(UpgradeRoller.reroll(state, options, _pool, rng).size(), 3)
	assert_eq(UpgradeRoller.get_rerolls_left(state, _pool), 0)


func test_the_fusion_a_card_belongs_to_is_named() -> void:
	var fusion := UpgradeRollFixture.fusion("firestorm", PackedStringArray(["fire_wave", "b"]))
	fusion.label = "Feuersturm"
	var wave := UpgradeRollFixture.option("fire_wave")
	var options: Array[AbilityUpgradeOption] = [fusion, wave]

	assert_eq(UpgradeRoller.find_fusions_needing(wave, options), ["Feuersturm"] as Array[String])
