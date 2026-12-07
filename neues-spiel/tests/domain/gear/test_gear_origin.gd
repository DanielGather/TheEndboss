extends GutTest
## `GearOrigin`: woher ein Rüstungs- oder Schmuckstück stammt und welche Werte es von dort auf
## Stufe 1 würfelt (für die Entwickler-Werkzeuge: kein Stück ohne gewürfelte Werte). Mit dem echten
## Inhalt. Aus den Configs: Die Set-Teile stehen in der Beute-Tabelle ihres Bosses (Warlock Stufe 1
## = T5 bis T4, Deathknight Stufe 1 = T3 bis T2); die acht neutralen Teile fallen zuerst in der
## Krypta (Stufe 1 = T6 bis T4, crypt_gear.tres) und auch auf dem Friedhof.

const CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func _assert_tiers_within(item_affixes: ItemAffixes, best: int, worst: int) -> void:
	for rolled in item_affixes.get_all():
		if rolled.tier != RolledAffix.NO_TIER:
			assert_between(rolled.tier, best, worst, String(rolled.affix_id))


func test_a_set_piece_comes_from_the_boss_whose_loot_table_lists_it() -> void:
	var warlock := GearOrigin.find_for_item("warlock_helm", content)
	var deathknight := GearOrigin.find_for_item("deathknight_signet", content)

	assert_eq(warlock.origin_id, "warlock")
	assert_same(warlock.source, content.get_boss_loot_table("warlock").gear_source)
	assert_eq(deathknight.origin_id, "deathknight")
	assert_same(deathknight.source, content.get_boss_loot_table("deathknight").gear_source)


func test_a_neutral_piece_comes_from_the_first_dungeon_that_drops_it() -> void:
	for item_id: String in ["gear_head", "gear_chest", "gear_neck", "gear_ring"]:
		var origin := GearOrigin.find_for_item(item_id, content)

		assert_eq(origin.origin_id, "crypt", item_id)
		assert_same(origin.source, content.dungeon.get_dungeon("crypt").loot.gear.source, item_id)


func test_an_item_no_source_gives_as_a_piece_has_no_origin() -> void:
	# Der Kupferstab fällt in der Krypta, aber als Stab, nicht als Teil; ein Rahmen fällt nie.
	for item_id: String in ["copper_staff", "copper_setting_frame", "ingot_copper", "unknown"]:
		assert_null(GearOrigin.find_for_item(item_id, content), item_id)


func test_every_armour_and_jewellery_piece_of_the_content_rolls_values() -> void:
	var rolled_count := 0
	for item in content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment == null or not GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
			continue
		# Unikate würfeln nur ihren Grundwert (test_unique_items).
		if equipment.is_unique():
			continue
		var item_affixes := GearOrigin.roll_affixes(equipment.id, content, _rng(3))

		assert_not_null(item_affixes, equipment.id)
		if item_affixes == null:
			continue
		rolled_count += 1
		assert_eq(item_affixes.affixes.size(), GearAffixConfig.AFFIXES_PER_PIECE, equipment.id)
		assert_eq(GearAffixCheck.find_problem(item_affixes, content.gear_affixes), "", equipment.id)

	assert_eq(rolled_count, 26, "8 neutrale, 10 Warlock- und 8 Deathknight-Teile")


func test_the_values_come_from_the_window_of_tier_one_and_carry_the_origin() -> void:
	for rng_seed in 30:
		var neutral := GearOrigin.roll_affixes("gear_ring", content, _rng(rng_seed))
		var warlock := GearOrigin.roll_affixes("warlock_ring", content, _rng(rng_seed))
		var deathknight := GearOrigin.roll_affixes("deathknight_helm", content, _rng(rng_seed))

		assert_eq(neutral.origin_id, "crypt")
		_assert_tiers_within(neutral, 4, 6)
		assert_eq(warlock.origin_id, "warlock")
		_assert_tiers_within(warlock, 4, 5)
		assert_eq(deathknight.origin_id, "deathknight")
		_assert_tiers_within(deathknight, 2, 3)


func test_the_same_seed_gives_the_same_piece() -> void:
	var first := GearOrigin.roll_affixes("warlock_helm", content, _rng(11))
	var second := GearOrigin.roll_affixes("warlock_helm", content, _rng(11))
	var other := GearOrigin.roll_affixes("warlock_helm", content, _rng(12))

	assert_eq(first.to_dict(), second.to_dict())
	assert_ne(first.to_dict(), other.to_dict())


func test_staffs_frames_bags_and_materials_roll_nothing() -> void:
	for item_id: String in [
		"novice_staff",
		"warlock_staff",
		"copper_setting_frame",
		"bag_ore",
		"ingot_copper",
		"unknown"
	]:
		assert_null(GearOrigin.roll_affixes(item_id, content, _rng(1)), item_id)
