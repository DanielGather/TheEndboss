extends GutTest
## Das Boss-Angebot ist gewürfelt (PRD Item-Affixe 4.7 und 6.2): Jedes angebotene Set-Teil trägt
## schon beim Anbieten Grundwert, Affixe, Sockel und Qualität, aus dem Tier-Fenster seines Bosses
## und seiner Boss-Stufe; die Qualität ist mindestens die der Boss-Stufe. Ein Stab hat keine Werte.
##
## Fenster aus der Config: Warlock Stufe 1 = T5 bis T4, ab Stufe 3 = T4 bis T3; Deathknight Stufe 1
## = T3 bis T2, ab Stufe 3 = T2 bis T1.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _roll(
	boss_id: String,
	boss_tier: int,
	seed_value: int,
	min_quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL
) -> BossLootOffer:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return BossLootOffer.roll(
		content.get_boss_loot_table(boss_id), rng, 2, min_quality, content, boss_tier
	)


func _assert_tiers_within(boss_id: String, boss_tier: int, best: int, worst: int) -> void:
	for seed_value in 40:
		var offer := _roll(boss_id, boss_tier, seed_value)
		for item_id in offer.offered_item_ids:
			var drop := offer.get_gear(item_id)
			assert_not_null(drop, item_id)
			if drop == null or drop.affixes == null:
				continue
			for rolled in drop.affixes.get_all():
				if rolled.tier == RolledAffix.NO_TIER:
					continue
				assert_between(rolled.tier, best, worst, "%s %s" % [item_id, rolled.affix_id])


func test_every_offered_set_piece_is_rolled_with_the_origin_of_its_boss() -> void:
	var offer := _roll("warlock", 1, 7)

	assert_gt(offer.offered_item_ids.size(), 0)
	for item_id in offer.offered_item_ids:
		var drop := offer.get_gear(item_id)
		assert_not_null(drop, item_id)
		if drop == null:
			continue
		assert_eq(drop.item_id, item_id)
		if content.get_item(item_id) is StaffItemDef:
			assert_null(drop.affixes, "ein Stab hat keine gewürfelten Werte")
			continue
		assert_eq(drop.affixes.affixes.size(), GearAffixConfig.AFFIXES_PER_PIECE)
		assert_eq(drop.affixes.origin_id, "warlock")


func test_the_tiers_come_from_the_window_of_the_boss_and_its_tier() -> void:
	_assert_tiers_within("warlock", 1, 4, 5)
	_assert_tiers_within("warlock", 3, 3, 4)
	_assert_tiers_within("deathknight", 1, 2, 3)
	_assert_tiers_within("deathknight", 4, 1, 2)


func test_the_quality_is_at_least_the_one_of_the_boss_tier() -> void:
	var seen_better := false
	for seed_value in 60:
		var offer := _roll("deathknight", 3, seed_value, ItemQuality.Tier.GOOD)
		for item_id in offer.offered_item_ids:
			var quality := offer.get_gear(item_id).quality
			assert_gte(quality, ItemQuality.Tier.GOOD, item_id)
			seen_better = seen_better or quality > ItemQuality.Tier.GOOD
	assert_true(seen_better, "die Qualität würfelt weiter nach oben")


func test_the_same_seed_gives_the_same_offer() -> void:
	var first := _roll("warlock", 2, 11)
	var second := _roll("warlock", 2, 11)

	assert_eq(first.offered_item_ids, second.offered_item_ids)
	for item_id in first.offered_item_ids:
		assert_eq(first.get_gear(item_id).to_dict(), second.get_gear(item_id).to_dict())


func test_an_offer_without_content_has_no_rolled_gear() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var offer := BossLootOffer.roll(content.get_boss_loot_table("warlock"), rng)

	assert_null(offer.get_gear(offer.offered_item_ids[0]))
