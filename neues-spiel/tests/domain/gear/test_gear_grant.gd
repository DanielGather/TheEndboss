extends SaveReaderTestCase
## `GearGrant` und `GearAffixStore`: gefundene Ausrüstung kommt ins Lager, mit Qualität,
## Kunstwerk-Effekt und gewürfelten Werten; was keinen Platz findet, wartet (PRD Item-Affixe 4.6).
## Dazu die Probe, die den ganzen Weg festhält: Rüstung, Schmuck, Stab, ein Kunstwerk und ein
## wartendes Stück gehen durch JSON und `SaveData.from_dict` mit dem echten Inhalt.

const CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(CONTENT_PATH) as GameContent


func _rolled(base_id: StringName, affix_one: StringName, affix_two: StringName) -> ItemAffixes:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(affix_one, 5, 0.25), RolledAffix.create(affix_two, 6, 0.75)
	]
	return ItemAffixes.create(RolledAffix.create(base_id, 6, 0.5), affixes, 1, "crypt")


func _helm(quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL, effect: String = "") -> GearDrop:
	return GearDrop.create(
		"gear_head", quality, effect, _rolled(&"life", &"frost_damage", &"area_of_effect")
	)


func _ring() -> GearDrop:
	return GearDrop.create(
		"gear_ring",
		ItemQuality.Tier.GOOD,
		"",
		_rolled(&"crit_chance", &"fire_damage", &"cooldown_reduction")
	)


func _staff() -> GearDrop:
	return GearDrop.create("copper_staff", ItemQuality.Tier.FINE, "", null)


func _forge_effect_id() -> String:
	return content.forge_artwork_effect_pool.entries[0].effect.id


func _new_save() -> SaveData:
	return SaveData.create_new(content)


## Ein Spielstand, dessen Lager bis auf das letzte Feld voll ist (nichts Größeres passt mehr).
func _save_with_full_storage() -> SaveData:
	var save_data := _new_save()
	var holdings := save_data.holdings
	var filler_index := 0
	while true:
		var addition := holdings.add_equipment_to_storage(
			"gear_chest", "filler-%d" % filler_index, ErrorCodes.GRID_NO_SPACE, "", content
		)
		if not addition.is_ok:
			break
		holdings = (addition as HoldingsAddition).holdings
		filler_index += 1
	return save_data.with_holdings(holdings)


func _storage_item_ids(save_data: SaveData) -> Array[String]:
	var item_ids: Array[String] = []
	for grid_entry in save_data.storage_grid:
		item_ids.append(grid_entry.item_id)
	return item_ids


func test_a_found_piece_lies_in_the_storage_with_its_rolled_values() -> void:
	var found: Array[GearDrop] = [_helm()]

	var grant := GearGrant.grant(_new_save(), found, content)

	var gear := grant.save_data.meta_progression.gear
	assert_has(_storage_item_ids(grant.save_data), "gear_head")
	assert_eq(grant.placed.size(), 1)
	assert_eq(grant.waiting_count, 0)
	assert_eq(gear.next_number, 1)
	assert_eq(gear.get_affixes("loot-0").base_value.affix_id, &"life")
	assert_false(grant.save_data.item_qualities.has("loot-0"), "Normal wird nicht gespeichert")


func test_quality_and_artwork_effect_are_written_for_the_instance() -> void:
	var found: Array[GearDrop] = [_ring(), _helm(ItemQuality.Tier.ARTWORK, _forge_effect_id())]

	var grant := GearGrant.grant(_new_save(), found, content)

	assert_eq(grant.save_data.item_qualities.get("loot-0"), ItemQuality.Tier.GOOD)
	assert_eq(grant.save_data.item_qualities.get("loot-1"), ItemQuality.Tier.ARTWORK)
	assert_eq(grant.save_data.item_artwork_effects.get("loot-1"), _forge_effect_id())
	assert_false(grant.save_data.item_artwork_effects.has("loot-0"))


func test_a_staff_gets_an_instance_and_a_quality_but_no_rolled_values() -> void:
	var found: Array[GearDrop] = [_staff()]

	var grant := GearGrant.grant(_new_save(), found, content)

	var gear := grant.save_data.meta_progression.gear
	assert_has(_storage_item_ids(grant.save_data), "copper_staff")
	assert_null(gear.get_affixes("loot-0"))
	assert_eq(gear.next_number, 1, "auch ein Stab verbraucht eine Nummer")
	assert_eq(grant.save_data.item_qualities.get("loot-0"), ItemQuality.Tier.FINE)


func test_a_piece_that_does_not_fit_waits_and_is_placed_first_next_time() -> void:
	var full := _save_with_full_storage()
	var found: Array[GearDrop] = [_helm()]

	var waiting := GearGrant.grant(full, found, content)

	assert_eq(waiting.waiting_count, 1)
	assert_eq(waiting.placed.size(), 0)
	assert_eq(waiting.save_data.meta_progression.gear.pending.size(), 1)
	assert_eq(waiting.save_data.meta_progression.gear.next_number, 0, "keine Nummer verbraucht")

	# Platz schaffen: ein Füllstück weg, dann ohne neue Funde noch einmal ablegen.
	var freed := waiting.save_data.with_holdings(
		waiting.save_data.holdings.without_instance("filler-0")
	)
	var nothing_new: Array[GearDrop] = []
	var placed := GearGrant.grant(freed, nothing_new, content)

	assert_eq(placed.waiting_count, 0)
	assert_eq(placed.save_data.meta_progression.gear.pending.size(), 0)
	assert_not_null(placed.save_data.meta_progression.gear.get_affixes("loot-0"))


func test_found_starter_pieces_are_counted_once_even_while_they_wait() -> void:
	var starter := GearDrop.create(
		"gear_hands",
		ItemQuality.Tier.NORMAL,
		"",
		_rolled(&"attack_damage", &"crit_damage", &"projectile_speed"),
		true
	)
	var found: Array[GearDrop] = [starter]
	var nothing_new: Array[GearDrop] = []

	var waiting := GearGrant.grant(_save_with_full_storage(), found, content)
	var again := GearGrant.grant(waiting.save_data, nothing_new, content)

	assert_eq(waiting.save_data.meta_progression.gear.starter_granted, 1)
	assert_eq(again.save_data.meta_progression.gear.starter_granted, 1, "nicht doppelt gezählt")


func test_a_find_of_an_item_that_no_longer_exists_does_not_wait_forever() -> void:
	var found: Array[GearDrop] = [GearDrop.create("ghost", ItemQuality.Tier.NORMAL, "", null)]

	var grant := GearGrant.grant(_new_save(), found, content)

	assert_eq(grant.waiting_count, 0)
	assert_eq(grant.placed.size(), 0)


func test_a_drop_survives_the_document() -> void:
	var read := GearDrop.from_dict(_helm(ItemQuality.Tier.ARTWORK, "effect_x").to_dict())
	var staff := GearDrop.from_dict(_staff().to_dict())

	assert_eq(read.item_id, "gear_head")
	assert_eq(read.quality, ItemQuality.Tier.ARTWORK)
	assert_eq(read.artwork_effect_id, "effect_x")
	assert_eq(read.affixes.affixes[0].affix_id, &"frost_damage")
	assert_null(staff.affixes)
	assert_null(GearDrop.from_dict({"item": "gear_head"}))
	assert_null(GearDrop.from_dict("gear_head"))


func test_armour_jewellery_staff_artwork_and_a_waiting_piece_survive_saving_and_loading() -> void:
	var found: Array[GearDrop] = [
		_helm(), _ring(), _staff(), _helm(ItemQuality.Tier.ARTWORK, _forge_effect_id())
	]
	var granted := GearGrant.grant(_new_save(), found, content).save_data
	var gear := granted.meta_progression.gear
	var waiting: Array[GearDrop] = [_ring()]
	var with_waiting := granted.with_meta_progression(
		granted.meta_progression.with_gear(gear.with_pending(waiting).with_starter_granted(2))
	)

	var document: Variant = SaveFixture.through_json(with_waiting.to_dict())
	var loaded := assert_loaded(read_document(document, content))

	var loaded_gear := loaded.meta_progression.gear
	assert_eq(_storage_item_ids(loaded).count("gear_head"), 2)
	assert_has(_storage_item_ids(loaded), "gear_ring")
	assert_has(_storage_item_ids(loaded), "copper_staff")
	assert_eq(loaded_gear.pieces.size(), 3, "zwei Helme und ein Ring; der Stab hat keine Werte")
	assert_eq(loaded_gear.next_number, 4)
	assert_eq(loaded_gear.starter_granted, 2)
	assert_eq(loaded_gear.pending.size(), 1)
	assert_eq(loaded_gear.pending[0].item_id, "gear_ring")
	assert_eq(loaded.item_qualities.get("loot-3"), ItemQuality.Tier.ARTWORK)
	assert_eq(loaded.item_artwork_effects.get("loot-3"), _forge_effect_id())
	assert_eq(loaded.item_qualities.get("loot-2"), ItemQuality.Tier.FINE, "der Stab")


func test_an_instance_number_that_was_never_issued_is_rejected() -> void:
	var found: Array[GearDrop] = [_helm()]
	var document := GearGrant.grant(_new_save(), found, content).save_data.to_dict()
	document["meta_progression"]["gear"]["next_number"] = 0

	assert_rejected(
		read_document(document, content), ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED, "loot-0"
	)


func test_both_resets_forget_the_finds_and_leave_a_save_that_loads() -> void:
	# Der Zähler der Instanz-IDs beginnt wieder bei 0: Kein Fund überlebt einen Reset, auch kein
	# Stab (er hat eine `loot-`-ID, aber keinen Eintrag unter `pieces`).
	var found: Array[GearDrop] = [_helm(), _staff(), _ring()]
	var played := GearGrant.grant(_new_save(), found, content).save_data
	var hard := SaveData.create_new(content).with_meta_progression(
		MetaProgressionReset.on_hard_reset(played.meta_progression, content.meta_progression.reset)
	)

	for reset_save: SaveData in [
		played.restarted_keeping_records(content), StaffStarter.ensure(hard, content)
	]:
		assert_eq(reset_save.meta_progression.gear.next_number, 0)
		assert_eq(reset_save.meta_progression.gear.pieces.size(), 0)
		assert_eq(reset_save.meta_progression.gear.starter_granted, 0)
		assert_loaded(read_document(SaveFixture.through_json(reset_save.to_dict()), content))
