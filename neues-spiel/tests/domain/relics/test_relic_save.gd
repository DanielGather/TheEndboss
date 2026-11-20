extends SaveReaderTestCase

# PRD_Sockel_Praegen 5 und 10: Sockel je Art und Qualität (nie gespeichert), die Relikte im
# Spielstand (Schema 20: Migration, Speichern und Laden, jeder Ablehnungsfall) und beide Resets
# leeren sie mit dem Inventar.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func _sockets(item_id: String, tier: ItemQuality.Tier = ItemQuality.Tier.NORMAL) -> int:
	return SocketRules.count_for(_content.get_item(item_id), tier, _content.socket_config)


func test_sockets_follow_kind_and_quality() -> void:
	assert_eq(_sockets("copper_ring"), 1, "Schmuck Normal")
	assert_eq(_sockets("copper_ring", ItemQuality.Tier.GOOD), 1)
	assert_eq(_sockets("copper_ring", ItemQuality.Tier.FINE), 1)
	assert_eq(_sockets("copper_ring", ItemQuality.Tier.MASTERWORK), 2)
	assert_eq(_sockets("copper_ring", ItemQuality.Tier.ARTWORK), 2)
	assert_eq(_sockets("iron_hat"), 1, "ohne Qualität")
	assert_eq(_sockets("copper_angle_frame"), 0, "Rahmen")
	assert_eq(_sockets("ingot_copper"), 0, "Material")
	assert_eq(_sockets("glutsplitter"), 0, "Relikt")


func test_a_fixed_number_on_the_item_wins() -> void:
	var hat := _content.get_item("iron_hat").duplicate() as GridEquipmentItemDef
	hat.socket_override = 3

	assert_eq(SocketRules.count_for(hat, ItemQuality.Tier.NORMAL, _content.socket_config), 3)


func test_a_relic_is_an_item_of_its_own_kind() -> void:
	var item := _content.get_item("seherauge") as RelicItemDef

	assert_not_null(item)
	assert_eq(ItemCategory.of(item), ItemCategory.Kind.RELIC)
	assert_eq(item.get_shape().get_cells().size(), 2, "1×2")
	assert_eq(_content.get_item_shapes_by_item_id()["glutsplitter"].get_cells().size(), 1)
	assert_eq(_content.get_display_name("magnetstein"), "Magnetstein")
	assert_eq(_content.validate(), [] as Array[String])


func _save_with_relics() -> SaveData:
	var save_data := SaveFixture.rich_save()
	var storage := save_data.holdings.storage_grid.duplicate()
	storage.append(SaveFixture.entry("relic-0", "glutsplitter", 11, 11))
	var holdings := (
		RelicHoldings
		. create_empty()
		. with_new_relic("relic-0", PackedFloat32Array([0.25]))
		. with_sockets(
			"crafted-0",
			[MintedRelic.create("magnetstein", PackedFloat32Array([0.5]))] as Array[MintedRelic]
		)
		. with_pending(
			[MintedRelic.create("seherauge", PackedFloat32Array())] as Array[MintedRelic]
		)
	)
	return save_data.with_storage_grid(storage).with_meta_progression(
		save_data.meta_progression.with_relics(holdings)
	)


func test_relics_survive_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_relics().to_dict())

	var relics := assert_loaded(read_document(document)).meta_progression.relics

	assert_eq(relics.next_relic_number, 1)
	assert_almost_eq(relics.relic_rolls["relic-0"][0], 0.25, 0.0001)
	assert_eq(relics.get_sockets("crafted-0")[0].relic_id, "magnetstein")
	assert_eq(relics.get_used_sockets("crafted-0", _content.relics), 1)
	assert_eq(relics.pending[0].relic_id, "seherauge")


func test_a_version_19_document_starts_without_relics() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 19
	(document["meta_progression"] as Dictionary).erase("relics")

	var upgraded: Dictionary = SaveMigration.upgrade(document.duplicate(true))
	var loaded := assert_loaded(read_document(document))

	assert_eq(
		loaded.meta_progression.relics.relic_rolls, {} as Dictionary[String, PackedFloat32Array]
	)
	assert_eq(SaveMigration.upgrade(upgraded.duplicate(true)), upgraded, "idempotent")


func test_a_roll_outside_zero_to_one_is_a_relic_error() -> void:
	var document := _save_with_relics().to_dict()
	document["meta_progression"]["relics"]["relic_rolls"]["relic-0"] = [1.5]

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_RELICS, "relics")


func test_an_unknown_relic_is_rejected() -> void:
	var document := _save_with_relics().to_dict()
	document["meta_progression"]["relics"]["pending"][0]["relic_id"] = "drachenzahn"

	assert_rejected(read_document(document), ErrorCodes.SAVE_UNKNOWN_RELIC, "drachenzahn")


func test_rolls_without_a_relic_in_storage_are_rejected() -> void:
	var document := _save_with_relics().to_dict()
	document["meta_progression"]["relics"]["relic_rolls"]["relic-7"] = [0.5]

	assert_rejected(read_document(document), ErrorCodes.SAVE_RELIC_UNKNOWN_INSTANCE, "relic-7")


func test_a_relic_in_storage_without_rolls_is_rejected() -> void:
	var document := _save_with_relics().to_dict()
	(document["meta_progression"]["relics"]["relic_rolls"] as Dictionary).erase("relic-0")

	assert_rejected(read_document(document), ErrorCodes.SAVE_RELIC_UNKNOWN_INSTANCE, "relic-0")


func test_sockets_on_something_that_is_not_equipment_are_rejected() -> void:
	var document := _save_with_relics().to_dict()
	document["meta_progression"]["relics"]["item_sockets"]["stack-0"] = [
		{"relic_id": "glutsplitter", "rolls_t": [0.5]}
	]

	assert_rejected(read_document(document), ErrorCodes.SAVE_RELIC_UNKNOWN_INSTANCE, "stack-0")


func test_more_relics_than_sockets_still_load() -> void:
	# Weniger Sockel nach einer Config-Änderung: Sie bleiben gespeichert und wirken nicht.
	var document := _save_with_relics().to_dict()
	document["meta_progression"]["relics"]["item_sockets"]["crafted-0"].append(
		{"relic_id": "seherauge", "rolls_t": []}
	)

	var relics := assert_loaded(read_document(document)).meta_progression.relics

	assert_eq(relics.get_used_sockets("crafted-0", _content.relics), 3)


func test_both_resets_empty_the_relics() -> void:
	var config := MetaProgressionResetConfig.new()
	config.level_survives_soft_reset = true
	config.level_survives_hard_reset = true
	var state := _save_with_relics().meta_progression

	for reset_state: MetaProgressionState in [
		MetaProgressionReset.on_soft_reset(state, config),
		MetaProgressionReset.on_hard_reset(state, config),
	]:
		var relics := reset_state.relics
		assert_eq(
			[relics.relic_rolls.size(), relics.item_sockets.size(), relics.pending.size()],
			[0, 0, 0]
		)
