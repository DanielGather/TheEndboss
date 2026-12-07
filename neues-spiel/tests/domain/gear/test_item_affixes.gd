extends GutTest
## `RolledAffix`, `ItemAffixes` und `GearAffixStore`: was ein Stück gewürfelt hat und wie es im
## Spielstand steht (PRD Item-Affixe 4.1 und 6.2). Hin und zurück durch das Dokument, dazu die
## Ablehnungsfälle.


func _piece() -> ItemAffixes:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"frost_damage", 5, 0.25),
		RolledAffix.create(&"extra_pierce", RolledAffix.NO_TIER, 0.0),
	]
	return ItemAffixes.create(RolledAffix.create(&"life", 6, 0.5), affixes, 2, "crypt")


func test_a_rolled_affix_survives_the_document() -> void:
	var rolled := RolledAffix.from_dict(RolledAffix.create(&"life", 3, 0.75).to_dict())

	assert_eq(rolled.affix_id, &"life")
	assert_eq(rolled.tier, 3)
	assert_eq(rolled.roll_t, 0.75)


func test_a_rolled_affix_rejects_wrong_keys_tiers_and_rolls() -> void:
	assert_null(RolledAffix.from_dict("life"))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": 3}))
	assert_null(RolledAffix.from_dict({"affix": "", "tier": 3, "t": 0.5}))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": 7, "t": 0.5}))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": -1, "t": 0.5}))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": 2.5, "t": 0.5}))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": 3, "t": 1.2}))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": 3, "t": -0.1}))
	assert_null(RolledAffix.from_dict({"affix": "life", "tier": 3, "t": 0.5, "extra": 1}))


func test_a_piece_survives_the_document_with_base_affixes_sockets_and_origin() -> void:
	var piece := ItemAffixes.from_dict(_piece().to_dict())

	assert_eq(piece.base_value.affix_id, &"life")
	assert_eq(piece.base_value.tier, 6)
	assert_eq(piece.affixes.size(), 2)
	assert_eq(piece.affixes[0].affix_id, &"frost_damage")
	assert_eq(piece.affixes[0].roll_t, 0.25)
	assert_eq(piece.affixes[1].tier, RolledAffix.NO_TIER, "Stückzahl-Affix ohne Tier")
	assert_eq(piece.socket_count, 2)
	assert_eq(piece.origin_id, "crypt")


func test_a_piece_lists_its_base_value_first() -> void:
	var all := _piece().get_all()

	assert_eq(all.size(), 3)
	assert_eq(all[0].affix_id, &"life")
	assert_eq(all[2].affix_id, &"extra_pierce")


func test_a_piece_may_carry_more_or_fewer_than_two_affixes() -> void:
	var no_affixes: Array[RolledAffix] = []
	var bare := ItemAffixes.create(RolledAffix.create(&"life", 6, 0.5), no_affixes, 0, "crypt")

	assert_eq(ItemAffixes.from_dict(bare.to_dict()).affixes.size(), 0)


func test_a_piece_rejects_a_missing_base_a_doubled_affix_and_bad_sockets() -> void:
	var document := _piece().to_dict()
	var without_base := document.duplicate(true)
	without_base["base"] = {}
	var doubled := document.duplicate(true)
	(doubled["affixes"] as Array).append({"affix": "frost_damage", "tier": 4, "t": 0.1})
	var same_as_base := document.duplicate(true)
	(same_as_base["affixes"] as Array).append({"affix": "life", "tier": 4, "t": 0.1})
	var negative := document.duplicate(true)
	negative["sockets"] = -1
	var missing_origin := document.duplicate(true)
	missing_origin.erase("origin")

	assert_null(ItemAffixes.from_dict(without_base))
	assert_null(ItemAffixes.from_dict(doubled), "derselbe Affix zweimal")
	assert_null(ItemAffixes.from_dict(same_as_base), "Affix gleich dem Grundwert")
	assert_null(ItemAffixes.from_dict(negative))
	assert_null(ItemAffixes.from_dict(missing_origin))


func test_the_store_keeps_pieces_by_instance_and_forgets_removed_ones() -> void:
	var store := GearAffixStore.create_empty().with_piece("loot-1", _piece())
	var with_two := store.with_piece("loot-2", _piece())
	var removed: Array[String] = ["loot-1", "ghost"]
	var after := with_two.without_pieces(removed)

	assert_not_null(store.get_affixes("loot-1"))
	assert_null(store.get_affixes("loot-2"), "der erste Stand bleibt, wie er war")
	assert_null(after.get_affixes("loot-1"))
	assert_not_null(after.get_affixes("loot-2"))
	assert_not_null(with_two.get_affixes("loot-1"), "auch dieser Stand bleibt")


func test_the_store_survives_the_document_and_rejects_a_broken_piece() -> void:
	var store := GearAffixStore.create_empty().with_piece("loot-1", _piece())

	var read := GearAffixStore.from_dict(store.to_dict())

	assert_eq(read.pieces.size(), 1)
	assert_eq(read.get_affixes("loot-1").origin_id, "crypt")
	var broken := store.to_dict()
	broken["pieces"]["loot-1"] = {"base": 1}
	assert_null(GearAffixStore.from_dict(broken))
	assert_null(GearAffixStore.from_dict([]))
	assert_null(GearAffixStore.from_dict({}), "seit Version 36 mit vier festen Feldern")
	assert_eq(GearAffixStore.from_dict(GearAffixStore.create_empty().to_dict()).pieces.size(), 0)


func test_the_store_counts_its_finds_and_keeps_waiting_ones() -> void:
	var store := GearAffixStore.create_empty()
	var first_id := store.next_instance_id()
	var with_one := store.with_new_piece(first_id, _piece())
	var drop := GearDrop.create("gear_ring", ItemQuality.Tier.NORMAL, "", _piece())
	var waiting: Array[GearDrop] = [drop]
	var read := GearAffixStore.from_dict(
		with_one.with_pending(waiting).with_starter_granted(2).to_dict()
	)

	assert_eq(first_id, "loot-0")
	assert_eq(with_one.next_instance_id(), "loot-1", "jede Nummer nur einmal")
	assert_eq(with_one.without_pieces([first_id] as Array[String]).next_instance_id(), "loot-1")
	assert_eq(read.next_number, 1)
	assert_eq(read.starter_granted, 2)
	assert_eq(read.pending.size(), 1)
	assert_eq(read.pending[0].item_id, "gear_ring")


func test_the_store_rejects_counters_that_are_no_whole_numbers_from_zero() -> void:
	for wrong: Variant in [-1, 1.5, "2", null]:
		var document := GearAffixStore.create_empty().to_dict()
		document["next_number"] = wrong
		assert_null(GearAffixStore.from_dict(document), str(wrong))


# Item-Umbau Teil 2 (Einschmelzen nach dem besten Tier, PRD Item-Affixe 4.10).


func test_the_best_tier_is_the_smallest_number_and_count_affixes_do_not_count() -> void:
	var piece := SaveFixture.rolled_piece(
		&"life",
		5,
		0.0,
		[SaveFixture.rolled(&"crit_chance", 3, 0.0), SaveFixture.rolled(&"extra_pierce", 0, 0.0)]
	)

	assert_eq(piece.get_best_tier(), 3)
	assert_eq(SaveFixture.rolled_piece(&"life", 6, 0.0).get_best_tier(), 6)
