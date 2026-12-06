extends GutTest
## `GearRunDrops`: die Ausrüstungs-Funde eines Laufs (PRD Item-Affixe 4.6). Chancen je Art des Toten
## und je Truhe, die sicheren Start-Teile zuerst, und ohne Config fällt nichts. Mit dem echten
## Inhalt; die Chancen von Hand aus dem PRD (normal 0,02 %, Elite 1,5 %, Bronze 35 % auf 1, Silber
## 1, Gold 2, Goblin 1).

const CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent


func _drops(
	dungeon_id: String, tier: int, starter_owed: int = 0, gear_seed: int = 1
) -> GearRunDrops:
	return GearRunDrops.create(
		content.dungeon.get_dungeon(dungeon_id), tier, content, starter_owed, gear_seed
	)


func test_a_run_in_a_dungeon_with_gear_is_active() -> void:
	assert_true(_drops("crypt", 1).is_active())
	assert_true(_drops("graveyard", 1).is_active())


func test_without_a_dungeon_gear_config_or_affixes_nothing_falls() -> void:
	var without_affixes := content.duplicate() as GameContent
	without_affixes.gear_affixes = null
	var crypt := content.dungeon.get_dungeon("crypt")
	var bare_dungeon := DungeonDef.new()

	var no_dungeon := GearRunDrops.create(null, 1, content, 2, 1)
	var no_gear := GearRunDrops.create(bare_dungeon, 1, content, 2, 1)
	var no_affixes := GearRunDrops.create(crypt, 1, without_affixes, 2, 1)

	for drops: GearRunDrops in [no_dungeon, no_gear, no_affixes]:
		assert_false(drops.is_active())
		assert_eq(drops.roll_for_death(true, true).size(), 0)
		assert_eq(drops.roll_for_chest(ChestTier.Tier.GOLD).size(), 0)


func test_elites_drop_gear_at_one_and_a_half_percent() -> void:
	var drops := _drops("crypt", 3)
	var found := 0

	for death_index in 20000:
		found += drops.roll_for_death(true, false).size()

	assert_almost_eq(found / 20000.0, 0.015, 0.004)


func test_normal_enemies_drop_gear_very_rarely() -> void:
	var drops := _drops("crypt", 3)
	var found := 0

	for death_index in 100000:
		found += drops.roll_for_death(false, false).size()

	# 0,02 % von 100 000 = 20; ein breites Band um den Erwartungswert.
	assert_between(found, 5, 45)


func test_the_treasure_goblin_always_gives_one_piece() -> void:
	var drops := _drops("crypt", 3)

	for death_index in 50:
		assert_eq(drops.roll_for_death(false, true).size(), 1)


func test_chests_hold_gear_by_their_tier() -> void:
	var drops := _drops("graveyard", 3)
	var bronze := 0

	for chest_index in 5000:
		bronze += drops.roll_for_chest(ChestTier.Tier.BRONZE).size()
		assert_eq(drops.roll_for_chest(ChestTier.Tier.SILVER).size(), 1)
		assert_eq(drops.roll_for_chest(ChestTier.Tier.GOLD).size(), 2)

	assert_almost_eq(bronze / 5000.0, 0.35, 0.03)


func test_a_find_carries_the_dungeon_as_its_origin_and_tiers_of_its_window() -> void:
	var drops := _drops("graveyard", 10)

	for chest_index in 200:
		for drop in drops.roll_for_chest(ChestTier.Tier.GOLD):
			if drop.affixes == null:
				continue
			assert_eq(drop.affixes.origin_id, "graveyard")
			for place in drop.affixes.get_all():
				if place.tier != RolledAffix.NO_TIER:
					assert_between(place.tier, 1, 3, "Friedhof Stufe 10: T3–T1")


func test_the_first_two_deaths_of_a_new_character_give_the_starter_pieces() -> void:
	var drops := _drops("crypt", 1, 2)

	var first := drops.roll_for_death(false, false)
	var second := drops.roll_for_death(false, false)
	var third := drops.roll_for_death(false, false)

	assert_eq(first.size(), 1)
	assert_true(first[0].is_starter)
	assert_eq(first[0].item_id, "gear_hands")
	assert_eq(second.size(), 1)
	assert_eq(second[0].item_id, "gear_chest")
	assert_eq(third.size(), 0, "danach nur noch die normale Chance")


func test_a_character_that_owes_one_starter_piece_gets_the_second_one() -> void:
	var drops := _drops("crypt", 1, 1)

	var first := drops.roll_for_death(false, false)

	assert_eq(first.size(), 1)
	assert_eq(first[0].item_id, "gear_chest")
	assert_eq(drops.roll_for_death(false, false).size(), 0)


func test_the_same_seed_gives_the_same_finds() -> void:
	var first := _drops("graveyard", 6, 0, 99)
	var second := _drops("graveyard", 6, 0, 99)

	for chest_index in 20:
		var one := first.roll_for_chest(ChestTier.Tier.GOLD)
		var two := second.roll_for_chest(ChestTier.Tier.GOLD)
		assert_eq(one.size(), two.size())
		for drop_index in one.size():
			assert_eq(one[drop_index].to_dict(), two[drop_index].to_dict())
