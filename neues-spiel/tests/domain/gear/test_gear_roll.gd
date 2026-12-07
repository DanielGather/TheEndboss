extends GutTest
## `GearRoll`: würfelt Grundwert, zwei Affixe, Tiers und Würfe (PRD Item-Affixe 4.1 bis 4.5) und
## die Zahl der Sockel (4.7). Mit dem echten Inhalt und festen Seeds; die Verteilungen über 10 000
## Würfe gegen die Gewichte aus dem PRD (drei Tiers 4 : 2 : 1, zwei Tiers 2 : 1, seltene Affixe ein
## Fünftel).

const CONTENT_PATH: String = "res://src/config/game_content.tres"
const SLOT = GridEquipmentItemDef.EquipmentSlot
const ROLLS: int = 10000
## Erlaubte Abweichung eines Anteils über 10 000 Würfe.
const TOLERANCE: float = 0.02

var content: GameContent
var config: GearAffixConfig


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent
	config = content.gear_affixes


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _source(dungeon_id: String) -> GearSourceDef:
	return content.dungeon.get_dungeon(dungeon_id).loot.gear.source


func _roll(
	slot: GridEquipmentItemDef.EquipmentSlot, dungeon_id: String, tier: int, rng_seed: int
) -> ItemAffixes:
	return GearRoll.roll(slot, _source(dungeon_id), tier, dungeon_id, 0, config, _rng(rng_seed))


func test_a_piece_has_a_base_value_of_its_slot_and_two_different_affixes() -> void:
	var pool := config.get_pool(SLOT.HEAD)
	var base_ids: Array[StringName] = []
	for entry in pool.base_values:
		base_ids.append(entry.affix_id)
	var affix_ids: Array[StringName] = []
	for entry in pool.affixes:
		affix_ids.append(entry.affix_id)

	for rng_seed in 200:
		var piece := _roll(SLOT.HEAD, "crypt", 6, rng_seed)

		assert_has(base_ids, piece.base_value.affix_id)
		assert_eq(piece.affixes.size(), 2)
		assert_has(affix_ids, piece.affixes[0].affix_id)
		assert_has(affix_ids, piece.affixes[1].affix_id)
		assert_ne(piece.affixes[0].affix_id, piece.affixes[1].affix_id, "nie doppelt")
		assert_ne(piece.affixes[0].affix_id, piece.base_value.affix_id, "nie der Grundwert")
		assert_ne(piece.affixes[1].affix_id, piece.base_value.affix_id, "nie der Grundwert")
		assert_eq(piece.origin_id, "crypt")


func test_the_same_seed_gives_the_same_piece() -> void:
	var first := _roll(SLOT.RING, "graveyard", 10, 42)
	var second := _roll(SLOT.RING, "graveyard", 10, 42)
	var other := _roll(SLOT.RING, "graveyard", 10, 43)

	assert_eq(first.to_dict(), second.to_dict())
	assert_ne(first.to_dict(), other.to_dict())


func test_every_place_rolls_its_tier_inside_the_window_of_the_source() -> void:
	for rng_seed in 300:
		for place in _roll(SLOT.CHEST, "crypt", 6, rng_seed).get_all():
			assert_between(place.tier, 4, 6, "Krypta Stufe 6: T6–T4")
		for place in _roll(SLOT.CHEST, "graveyard", 10, rng_seed).get_all():
			assert_between(place.tier, 1, 4, "Friedhof Stufe 10: T4–T1")
		for place in _roll(SLOT.CHEST, "crypt", 1, rng_seed).get_all():
			assert_between(place.tier, 4, 6, "Krypta Stufe 1: T6–T4")


func test_three_tiers_fall_four_to_two_to_one_and_two_tiers_two_to_one() -> void:
	var three := GearTierWindowDef.new()
	three.best_tier = 4
	three.worst_tier = 6
	var two := GearTierWindowDef.new()
	two.best_tier = 1
	two.worst_tier = 2
	var counts_three: Dictionary[int, int] = {4: 0, 5: 0, 6: 0}
	var counts_two: Dictionary[int, int] = {1: 0, 2: 0}
	var rng := _rng(7)

	for roll_index in ROLLS:
		counts_three[GearRoll.roll_tier(three, 0.5, rng)] += 1
		counts_two[GearRoll.roll_tier(two, 0.5, rng)] += 1

	assert_almost_eq(counts_three[6] / float(ROLLS), 4.0 / 7.0, TOLERANCE, "T6: 57 %")
	assert_almost_eq(counts_three[5] / float(ROLLS), 2.0 / 7.0, TOLERANCE, "T5: 29 %")
	assert_almost_eq(counts_three[4] / float(ROLLS), 1.0 / 7.0, TOLERANCE, "T4: 14 %")
	assert_almost_eq(counts_two[2] / float(ROLLS), 2.0 / 3.0, TOLERANCE, "T2: 67 %")
	assert_almost_eq(counts_two[1] / float(ROLLS), 1.0 / 3.0, TOLERANCE, "T1: 33 %")


## Breite Fenster ab Stufe 1 (Daniel 08.12.): Schon in der Krypta Stufe 1 fallen T6, T5 und T4
## (4 : 2 : 1), und die Plätze eines Stücks würfeln ihr Tier jeder für sich.
func test_crypt_stage_one_mixes_t6_to_t4_also_on_one_piece() -> void:
	var counts: Dictionary[int, int] = {4: 0, 5: 0, 6: 0}
	var mixed_pieces := 0
	for rng_seed in ROLLS / 10:
		var tiers: Array[int] = []
		for place in _roll(SLOT.CHEST, "crypt", 1, rng_seed).get_all():
			if place.tier == RolledAffix.NO_TIER:
				continue
			counts[place.tier] += 1
			if not tiers.has(place.tier):
				tiers.append(place.tier)
		if tiers.size() > 1:
			mixed_pieces += 1
	var total := float(counts[4] + counts[5] + counts[6])

	assert_almost_eq(counts[6] / total, 4.0 / 7.0, TOLERANCE * 2.0, "T6: 57 %")
	assert_almost_eq(counts[5] / total, 2.0 / 7.0, TOLERANCE * 2.0, "T5: 29 %")
	assert_almost_eq(counts[4] / total, 1.0 / 7.0, TOLERANCE * 2.0, "T4: 14 %")
	assert_gt(mixed_pieces, ROLLS / 20, "mehr als die Hälfte der Stücke mit verschiedenen Tiers")


func test_a_window_with_own_weights_rolls_by_them_instead_of_the_factor() -> void:
	var window := GearTierWindowDef.new()
	window.best_tier = 1
	window.worst_tier = 4
	window.tier_weights = [1.0, 2.0, 2.0, 2.0]
	var counts: Dictionary[int, int] = {1: 0, 2: 0, 3: 0, 4: 0}
	var rng := _rng(11)

	for roll_index in ROLLS:
		counts[GearRoll.roll_tier(window, 0.5, rng)] += 1

	assert_almost_eq(counts[4] / float(ROLLS), 1.0 / 7.0, TOLERANCE, "T4: 14 %")
	assert_almost_eq(counts[3] / float(ROLLS), 2.0 / 7.0, TOLERANCE, "T3: 29 %")
	assert_almost_eq(counts[2] / float(ROLLS), 2.0 / 7.0, TOLERANCE, "T2: 29 %")
	assert_almost_eq(counts[1] / float(ROLLS), 2.0 / 7.0, TOLERANCE, "T1: 29 %")


func test_a_roll_takes_one_random_value_with_or_without_own_weights() -> void:
	var window := GearTierWindowDef.new()
	window.best_tier = 4
	window.worst_tier = 6
	var geometric_rng := _rng(5)
	var weighted_rng := _rng(5)
	GearRoll.roll_tier(window, 0.5, geometric_rng)
	window.tier_weights = [1.0, 1.0, 1.0]
	GearRoll.roll_tier(window, 0.5, weighted_rng)

	assert_eq(geometric_rng.randf(), weighted_rng.randf(), "derselbe Stand danach")


func test_count_affixes_never_fall_in_the_crypt_and_rarely_in_the_graveyard() -> void:
	var count_ids: Array[StringName] = [&"extra_pierce", &"extra_chain_jump", &"extra_projectile"]
	var graveyard_low := 0
	var projectiles_low := 0
	var projectiles_high := 0
	var rng := _rng(11)
	var crypt := _source("crypt")
	var graveyard := _source("graveyard")

	for roll_index in ROLLS:
		for place in GearRoll.roll(SLOT.HANDS, crypt, 10, "crypt", 0, config, rng).affixes:
			assert_does_not_have(count_ids, place.affix_id)
		for place in GearRoll.roll(SLOT.HANDS, graveyard, 5, "graveyard", 0, config, rng).affixes:
			graveyard_low += 1 if count_ids.has(place.affix_id) else 0
			projectiles_low += 1 if place.affix_id == &"extra_projectile" else 0
			if count_ids.has(place.affix_id):
				assert_eq(place.tier, RolledAffix.NO_TIER)
		for place in GearRoll.roll(SLOT.HANDS, graveyard, 6, "graveyard", 0, config, rng).affixes:
			projectiles_high += 1 if place.affix_id == &"extra_projectile" else 0

	assert_eq(projectiles_low, 0, "+1 Geschoss erst ab Friedhof Stufe 6")
	assert_gt(graveyard_low, 0, "Durchschlag und Kettensprung ab Stufe 1")
	assert_gt(projectiles_high, 0)
	# Je Stück höchstens einer von zwei Plätzen; vier normale Affixe wiegen je 1, ein seltener 0,2.
	assert_lt(projectiles_high / float(ROLLS), 0.15, "selten")


func test_the_base_values_of_a_slot_fall_equally_often() -> void:
	var counts: Dictionary[StringName, int] = {&"life": 0, &"barrier": 0, &"life_regen": 0}
	var rng := _rng(3)
	var crypt := _source("crypt")

	for roll_index in ROLLS:
		var piece := GearRoll.roll(SLOT.CHEST, crypt, 1, "crypt", 0, config, rng)
		counts[piece.base_value.affix_id] += 1

	for affix_id: StringName in counts:
		assert_almost_eq(counts[affix_id] / float(ROLLS), 1.0 / 3.0, TOLERANCE, String(affix_id))


func test_a_slot_without_a_pool_rolls_nothing() -> void:
	assert_null(_roll(SLOT.WEAPON, "crypt", 1, 1), "Stäbe haben keine Affixe")
	assert_null(_roll(SLOT.FRAME, "crypt", 1, 1), "Rahmen haben keine Affixe")


func test_the_socket_count_is_given_to_the_piece_as_it_is() -> void:
	var piece := GearRoll.roll(SLOT.HEAD, _source("crypt"), 1, "crypt", 2, config, _rng(1))

	assert_eq(piece.socket_count, 2)


func test_sockets_fall_fifty_forty_ten_and_only_on_slots_with_sockets() -> void:
	var counts: Dictionary[int, int] = {0: 0, 1: 0, 2: 0}
	var rng := _rng(5)

	for roll_index in ROLLS:
		counts[GearRoll.roll_socket_count(SLOT.HEAD, content.socket_config, rng)] += 1
		assert_eq(GearRoll.roll_socket_count(SLOT.HANDS, content.socket_config, rng), 0)

	assert_almost_eq(counts[0] / float(ROLLS), 0.5, TOLERANCE, "kein Sockel")
	assert_almost_eq(counts[1] / float(ROLLS), 0.4, TOLERANCE, "ein Sockel")
	assert_almost_eq(counts[2] / float(ROLLS), 0.1, TOLERANCE, "zwei Sockel")
