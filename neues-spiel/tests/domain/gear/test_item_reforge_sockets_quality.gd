extends GutTest

# Item-Umbau Teil 2, Etappe 3 (PRD Item-Umschmieden 5): Sockel hinzufügen mit Geisteressenz und
# Qualität neu würfeln mit Knochenstaub. Echter Inhalt. Erwartet von Hand aus dem PRD: Der erste
# Sockel kostet 1 Geisteressenz, der zweite 2, der dritte 4, der vierte 8; höchstens 4 Sockel, nur
# Kopf, Schultern, Hals und Ring. Der Qualitäts-Wurf kostet 3 Knochenstaub und würfelt mit den
# Chancen des Funds: Normal 60 %, Gut 25 %, Erlesen 10 %, Meisterwerk 4 %, Kunstwerk 1 %.

const PIECE: String = "piece-1"
const TIER := ItemQuality.Tier

var content: GameContent


func before_all() -> void:
	content = SaveFixture.load_content()


## Ein Krypta-Stück mit so vielen Sockeln im Lager, dazu diese Materialien.
func _save(
	socket_count: int,
	materials: Dictionary[String, int],
	item_id: String = "gear_head",
	quality: ItemQuality.Tier = TIER.NORMAL,
	effect_id: String = ""
) -> SaveData:
	var piece := SaveFixture.rolled_piece(
		&"life", 6, 0.3, [SaveFixture.rolled(&"life_regen", 6, 0.0)], socket_count, "crypt"
	)
	var save := SaveFixture.with_materials(SaveData.create_new(content), materials, content)
	save = SaveFixture.with_gear_piece(save, PIECE, item_id, piece, false, content)
	if quality == TIER.NORMAL:
		return save
	var qualities: Dictionary[String, int] = save.item_qualities.duplicate()
	qualities[PIECE] = quality
	var effects: Dictionary[String, String] = save.item_artwork_effects.duplicate()
	if not effect_id.is_empty():
		effects[PIECE] = effect_id
	return save.with_quality_data(qualities, effects)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _plan_socket(save: SaveData) -> Outcome:
	return ItemReforge.plan_add_socket(save.holdings, save.meta_progression.gear, PIECE, content)


func _plan_quality(save: SaveData, rng: RandomNumberGenerator) -> Outcome:
	return ItemReforge.plan_reroll_quality(
		save.holdings,
		save.meta_progression.gear,
		save.item_qualities,
		save.item_artwork_effects,
		PIECE,
		content,
		rng
	)


# Sockel (PRD 5.1)


func test_each_socket_costs_double_the_one_before() -> void:
	var expected_costs := [1, 2, 4, 8]
	for socket_count in 4:
		var save := _save(socket_count, {"spirit_essence": 20})

		assert_eq(
			ItemReforge.get_socket_cost(save.meta_progression.gear, PIECE, content),
			{"spirit_essence": expected_costs[socket_count]} as Dictionary[String, int],
			"Sockel Nummer %d" % (socket_count + 1)
		)
		var plan := _plan_socket(save) as ReforgePlan
		assert_eq(plan.affixes_after.socket_count, socket_count + 1)
		assert_eq(plan.holdings_after.count_of("spirit_essence"), 20 - expected_costs[socket_count])


func test_a_new_socket_keeps_everything_else_on_the_piece() -> void:
	var save := _save(1, {"spirit_essence": 5})

	var plan := _plan_socket(save) as ReforgePlan

	var before := plan.affixes_before.to_dict()
	var after := plan.affixes_after.to_dict()
	before.erase("sockets")
	after.erase("sockets")
	assert_eq(after, before)
	assert_false(plan.changes_quality)


func test_a_minted_relic_stays_in_its_socket() -> void:
	var save := _save(1, {"spirit_essence": 5})
	var minted: Array[MintedRelic] = [MintedRelic.create("relic_test", PackedFloat32Array([0.5]))]
	var relics := save.meta_progression.relics.with_sockets(PIECE, minted)
	save = save.with_meta_progression(save.meta_progression.with_relics(relics))

	var applied := ItemReforge.apply(save, _plan_socket(save) as ReforgePlan)

	assert_eq(applied.meta_progression.relics.get_sockets(PIECE).size(), 1)
	assert_eq(applied.meta_progression.gear.get_affixes(PIECE).socket_count, 2)


func test_four_sockets_are_the_limit() -> void:
	var save := _save(4, {"spirit_essence": 20})

	assert_eq(_plan_socket(save).code, ErrorCodes.REFORGE_MAX_SOCKETS)
	assert_eq(
		ItemReforge.get_socket_cost(save.meta_progression.gear, PIECE, content).size(),
		0,
		"kein weiterer Sockel, keine Kosten"
	)


func test_a_chest_piece_gets_no_socket() -> void:
	var save := _save(0, {"spirit_essence": 5}, "gear_chest")

	assert_eq(_plan_socket(save).code, ErrorCodes.REFORGE_NO_SOCKETS_ON_TYPE)


func test_the_socket_types_are_head_shoulders_neck_and_ring() -> void:
	for item_id: String in ["gear_head", "gear_shoulders", "gear_neck", "gear_ring"]:
		assert_true(_plan_socket(_save(0, {"spirit_essence": 1}, item_id)).is_ok, item_id)


func test_too_little_spirit_essence_is_refused() -> void:
	var save := _save(2, {"spirit_essence": 3})

	var outcome := _plan_socket(save)

	assert_eq(outcome.code, ErrorCodes.REFORGE_NO_MATERIAL)
	assert_eq(outcome.message, "Es fehlt: 1 × Geisteressenz.", "4 nötig, 3 im Besitz")


func test_the_message_names_what_is_missing_not_the_whole_cost() -> void:
	# Der dritte Sockel kostet 4 Geisteressenzen; mit einer im Besitz fehlen 3.
	var save := _save(2, {"spirit_essence": 1})

	assert_eq(_plan_socket(save).message, "Es fehlt: 3 × Geisteressenz.")


func test_a_piece_without_affixes_gets_no_socket() -> void:
	var save := _save(0, {"spirit_essence": 5})

	var outcome := ItemReforge.check_add_socket(
		save.holdings, save.meta_progression.gear, "nope", content
	)

	assert_eq(outcome.code, ErrorCodes.REFORGE_NOT_REFORGEABLE)


# Qualität (PRD 5.2)


func test_a_quality_reroll_costs_three_bone_dust() -> void:
	var save := _save(0, {"bone_dust": 4})

	assert_eq(ItemReforge.get_quality_cost(content), {"bone_dust": 3} as Dictionary[String, int])
	var plan := _plan_quality(save, _rng(1)) as ReforgePlan
	assert_true(plan.changes_quality)
	assert_eq(plan.holdings_after.count_of("bone_dust"), 1)
	assert_eq(plan.affixes_after.to_dict(), plan.affixes_before.to_dict(), "Affixe bleiben")


func test_too_little_bone_dust_is_refused_without_a_roll() -> void:
	var save := _save(0, {"bone_dust": 2})
	var rng := _rng(4)
	var twin := _rng(4)

	assert_eq(_plan_quality(save, rng).code, ErrorCodes.REFORGE_NO_MATERIAL)
	assert_eq(rng.randf(), twin.randf())


func test_the_quality_follows_the_find_chances_over_10000_rolls() -> void:
	var save := _save(0, {"bone_dust": 3})
	var rng := _rng(77)
	var counts := {}
	for attempt in 10000:
		var plan := _plan_quality(save, rng) as ReforgePlan
		counts[plan.quality_after] = counts.get(plan.quality_after, 0) + 1
	var expected := {
		TIER.NORMAL: 0.60,
		TIER.GOOD: 0.25,
		TIER.FINE: 0.10,
		TIER.MASTERWORK: 0.04,
		TIER.ARTWORK: 0.01
	}
	for tier: ItemQuality.Tier in expected:
		assert_almost_eq(
			counts.get(tier, 0) / 10000.0, expected[tier], 0.012, ItemQuality.get_key_name(tier)
		)


## Ein Seed, mit dem der Wurf diese Qualität ergibt.
func _seed_for(save: SaveData, wanted: ItemQuality.Tier) -> int:
	for seed_value in 5000:
		var plan := _plan_quality(save, _rng(seed_value)) as ReforgePlan
		if plan.quality_after == wanted:
			return seed_value
	return -1


func test_a_piece_that_becomes_an_artwork_gets_an_effect_of_its_pool() -> void:
	var save := _save(0, {"bone_dust": 3})
	var seed_value := _seed_for(save, TIER.ARTWORK)
	assert_gt(seed_value, -1)

	var plan := _plan_quality(save, _rng(seed_value)) as ReforgePlan

	assert_ne(plan.artwork_effect_after, "")
	assert_not_null(content.forge_artwork_effect_pool.get_effect(plan.artwork_effect_after))
	var applied := ItemReforge.apply(save, plan)
	assert_eq(applied.item_qualities[PIECE], TIER.ARTWORK)
	assert_eq(applied.item_artwork_effects[PIECE], plan.artwork_effect_after)


func test_jewellery_draws_its_artwork_effect_from_the_jeweler_pool() -> void:
	var save := _save(0, {"bone_dust": 3}, "gear_ring")
	var plan := _plan_quality(save, _rng(_seed_for(save, TIER.ARTWORK))) as ReforgePlan

	assert_not_null(content.artwork_effect_pool.get_effect(plan.artwork_effect_after))


func test_an_artwork_that_loses_its_quality_loses_its_effect() -> void:
	var save := _save(0, {"bone_dust": 3}, "gear_head", TIER.ARTWORK, "twin_fire")
	var plan := _plan_quality(save, _rng(_seed_for(save, TIER.GOOD))) as ReforgePlan

	assert_eq(plan.quality_before, TIER.ARTWORK)
	assert_eq(plan.artwork_effect_before, "twin_fire")
	assert_eq(plan.artwork_effect_after, "")
	var applied := ItemReforge.apply(save, plan)
	assert_eq(applied.item_qualities[PIECE], TIER.GOOD)
	assert_false(applied.item_artwork_effects.has(PIECE))


func test_a_piece_that_rolls_normal_has_no_stored_quality() -> void:
	var save := _save(0, {"bone_dust": 3}, "gear_head", TIER.FINE)
	var plan := _plan_quality(save, _rng(_seed_for(save, TIER.NORMAL))) as ReforgePlan

	assert_false(ItemReforge.apply(save, plan).item_qualities.has(PIECE))


func test_an_artwork_that_stays_an_artwork_keeps_its_effect() -> void:
	var save := _save(0, {"bone_dust": 3}, "gear_head", TIER.ARTWORK, "twin_fire")
	var plan := _plan_quality(save, _rng(_seed_for(save, TIER.ARTWORK))) as ReforgePlan

	assert_eq(plan.artwork_effect_after, "twin_fire")


func test_a_quality_from_masterwork_on_asks_for_confirmation() -> void:
	assert_false(ItemReforge.needs_quality_confirmation(TIER.NORMAL, content))
	assert_false(ItemReforge.needs_quality_confirmation(TIER.FINE, content))
	assert_true(ItemReforge.needs_quality_confirmation(TIER.MASTERWORK, content))
	assert_true(ItemReforge.needs_quality_confirmation(TIER.ARTWORK, content))


func test_a_piece_without_affixes_gets_no_quality_reroll() -> void:
	var save := _save(0, {"bone_dust": 3})

	var outcome := ItemReforge.check_reroll_quality(
		save.holdings, save.meta_progression.gear, "nope", content
	)

	assert_eq(outcome.code, ErrorCodes.REFORGE_NOT_REFORGEABLE)
