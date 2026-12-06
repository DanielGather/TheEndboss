extends GutTest
## `GearFind`: würfelt einen Fund (PRD Item-Affixe 4.6 bis 4.8): Qualität nach den Fund-Chancen,
## Teil oder Stab, Affixe und Sockel, bei einem Kunstwerk ein Effekt aus dem Pool seiner Art, und
## die einfachen Start-Teile. Mit dem echten Inhalt und festen Seeds.

const CONTENT_PATH: String = "res://src/config/game_content.tres"
const ROLLS: int = 10000
const TOLERANCE: float = 0.02

var content: GameContent


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _gear(dungeon_id: String) -> GearDropConfig:
	return content.dungeon.get_dungeon(dungeon_id).loot.gear


## Der echte Inhalt, aber jeder Fund ist ein Kunstwerk.
func _content_with_only_artworks() -> GameContent:
	var copy := content.duplicate() as GameContent
	copy.quality_config = content.quality_config.duplicate(true) as QualityConfig
	for tier_def in copy.quality_config.tiers:
		tier_def.find_chance = 1.0 if tier_def.tier == ItemQuality.Tier.ARTWORK else 0.0
	return copy


func test_the_quality_of_a_find_follows_the_find_chances() -> void:
	var counts: Dictionary[int, int] = {}
	var rng := _rng(1)

	for roll_index in ROLLS:
		var tier := GearFind.roll_quality(content.quality_config, rng)
		counts[tier] = counts.get(tier, 0) + 1

	assert_almost_eq(counts[ItemQuality.Tier.NORMAL] / float(ROLLS), 0.60, TOLERANCE)
	assert_almost_eq(counts[ItemQuality.Tier.GOOD] / float(ROLLS), 0.25, TOLERANCE)
	assert_almost_eq(counts[ItemQuality.Tier.FINE] / float(ROLLS), 0.10, TOLERANCE)
	assert_almost_eq(counts[ItemQuality.Tier.MASTERWORK] / float(ROLLS), 0.04, TOLERANCE)
	assert_almost_eq(counts.get(ItemQuality.Tier.ARTWORK, 0) / float(ROLLS), 0.01, 0.005)


func test_one_find_in_ten_is_a_staff_that_may_fall_on_this_tier() -> void:
	var gear := _gear("graveyard")
	var staffs_low := 0
	var volleys_low := 0
	var volleys_high := 0
	var rng := _rng(2)

	for roll_index in ROLLS:
		var low := GearFind.roll_item_id(gear, 1, rng)
		staffs_low += 1 if low.begins_with("iron_staff") else 0
		volleys_low += 1 if low == "iron_staff_volley" else 0
		volleys_high += 1 if GearFind.roll_item_id(gear, 5, rng) == "iron_staff_volley" else 0

	assert_almost_eq(staffs_low / float(ROLLS), 0.10, TOLERANCE)
	assert_eq(volleys_low, 0, "der Salven-Stab erst ab Stufe 5")
	assert_gt(volleys_high, 0)


func test_the_eight_pieces_fall_equally_often() -> void:
	var counts: Dictionary[String, int] = {}
	var rng := _rng(3)
	var gear := _gear("crypt")

	for roll_index in ROLLS:
		var item_id := GearFind.roll_item_id(gear, 1, rng)
		counts[item_id] = counts.get(item_id, 0) + 1

	for piece in gear.pieces:
		# 90 % der Funde sind Teile, acht gleich häufige: je 11,25 %.
		assert_almost_eq(counts[piece.item_id] / float(ROLLS), 0.9 / 8.0, TOLERANCE, piece.item_id)


func test_an_armour_piece_rolls_affixes_and_a_quality() -> void:
	var gear := _gear("graveyard")

	var drop := GearFind.roll_piece("gear_head", gear.source, 6, "graveyard", content, _rng(4))

	assert_eq(drop.item_id, "gear_head")
	assert_not_null(drop.affixes)
	assert_eq(drop.affixes.affixes.size(), 2)
	assert_eq(drop.affixes.origin_id, "graveyard")
	assert_between(drop.affixes.socket_count, 0, 2)
	assert_false(drop.is_starter)


func test_a_piece_without_socket_slots_never_has_sockets() -> void:
	var gear := _gear("crypt")
	var rng := _rng(5)

	for roll_index in 200:
		var drop := GearFind.roll_piece("gear_hands", gear.source, 1, "crypt", content, rng)
		assert_eq(drop.affixes.socket_count, 0)


func test_a_staff_rolls_a_quality_but_no_affixes() -> void:
	var gear := _gear("crypt")

	var drop := GearFind.roll_piece("copper_staff", gear.source, 1, "crypt", content, _rng(6))

	assert_eq(drop.item_id, "copper_staff")
	assert_null(drop.affixes)


func test_an_unknown_item_gives_no_find() -> void:
	var gear := _gear("crypt")

	assert_null(GearFind.roll_piece("ghost", gear.source, 1, "crypt", content, _rng(7)))
	assert_null(GearFind.roll_piece("raw_ore_copper", gear.source, 1, "crypt", content, _rng(7)))


func test_an_artwork_gets_an_effect_from_the_pool_of_its_kind() -> void:
	var artworks := _content_with_only_artworks()
	var gear := _gear("crypt")
	var jeweller_ids: Array[String] = []
	for entry in content.artwork_effect_pool.entries:
		jeweller_ids.append(entry.effect.id)
	var forge_ids: Array[String] = []
	for entry in content.forge_artwork_effect_pool.entries:
		forge_ids.append(entry.effect.id)

	var ring := GearFind.roll_piece("gear_ring", gear.source, 1, "crypt", artworks, _rng(8))
	var helm := GearFind.roll_piece("gear_head", gear.source, 1, "crypt", artworks, _rng(8))
	var staff := GearFind.roll_piece("copper_staff", gear.source, 1, "crypt", artworks, _rng(8))

	assert_eq(ring.quality, ItemQuality.Tier.ARTWORK)
	assert_has(jeweller_ids, ring.artwork_effect_id, "Schmuck: Pool des Juweliers")
	assert_has(forge_ids, helm.artwork_effect_id, "Rüstung: Pool der Schmiede")
	assert_has(forge_ids, staff.artwork_effect_id, "Stab: wie beim Herstellen bisher")


func test_a_find_that_is_no_artwork_has_no_effect() -> void:
	var gear := _gear("crypt")
	var rng := _rng(9)

	for roll_index in 300:
		var drop := GearFind.roll_piece("gear_ring", gear.source, 1, "crypt", content, rng)
		if drop.quality != ItemQuality.Tier.ARTWORK:
			assert_eq(drop.artwork_effect_id, "")


func test_the_two_starter_pieces_are_gloves_with_attack_and_a_chest_with_life() -> void:
	var starters := content.gear_affixes.starter_pieces

	assert_eq(starters.size(), 2)
	assert_eq(starters[0].item_id, "gear_hands")
	assert_eq(starters[0].base_affix_id, &"attack_damage")
	assert_eq(starters[1].item_id, "gear_chest")
	assert_eq(starters[1].base_affix_id, &"life")


func test_a_starter_piece_is_simple_normal_worst_tier_no_socket() -> void:
	var starter := content.gear_affixes.starter_pieces[1]

	for rng_seed in 100:
		var drop := GearFind.roll_starter_piece(starter, "crypt", content, _rng(rng_seed))

		assert_true(drop.is_starter)
		assert_eq(drop.quality, ItemQuality.Tier.NORMAL)
		assert_eq(drop.artwork_effect_id, "")
		assert_eq(drop.affixes.base_value.affix_id, &"life", "der Grundwert steht fest")
		assert_eq(drop.affixes.socket_count, 0)
		assert_eq(drop.affixes.affixes.size(), 2)
		for place in drop.affixes.get_all():
			assert_eq(place.tier, GearAffixDef.TIER_COUNT, "alles im schlechtesten Tier")
			assert_ne(String(place.affix_id).begins_with("extra_"), true, "kein Stückzahl-Affix")
		assert_ne(drop.affixes.affixes[0].affix_id, &"life")
		assert_ne(drop.affixes.affixes[1].affix_id, &"life")
