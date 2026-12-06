extends SaveReaderTestCase

# Neu, ohne Vorbild in TheIdle (PRD Item-Affixe 6.2, Etappe 3): Was ein Rüstungs- oder Schmuckstück
# gewürfelt hat, steht im Spielstand bei der Meta-Progression (Schema 35: `gear`, Instanz-ID ->
# Grundwert, Affixe, Sockel, Herkunft). Verkaufen, Einschmelzen und Zerstören vergessen das Stück,
# beide Resets leeren alles.


func _piece(base_id: StringName = &"life") -> ItemAffixes:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"frost_damage", 5, 0.25),
		RolledAffix.create(&"area_of_effect", 6, 1.0),
	]
	return ItemAffixes.create(RolledAffix.create(base_id, 6, 0.5), affixes, 1, "crypt")


## Der Hut im aktiven Raster (`crafted-0`, Kopf) hat gewürfelte Werte.
func _save_with_gear(instance_id: String = "crafted-0") -> SaveData:
	var save_data := SaveFixture.rich_save()
	var gear := save_data.meta_progression.gear.with_piece(instance_id, _piece())
	return save_data.with_meta_progression(save_data.meta_progression.with_gear(gear))


func test_the_schema_has_the_gear_since_version_35() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 35)
	assert_true(SaveFixture.rich_document()["meta_progression"].has("gear"))


func test_a_new_save_has_no_rolled_gear() -> void:
	assert_eq(
		SaveData.create_new(SaveFixture.load_content()).meta_progression.gear.pieces.size(), 0
	)


func test_the_gear_survives_saving_and_loading_through_json() -> void:
	var document: Variant = SaveFixture.through_json(_save_with_gear().to_dict())

	var loaded := assert_loaded(read_document(document))

	var piece := loaded.meta_progression.gear.get_affixes("crafted-0")
	assert_not_null(piece)
	if piece == null:
		return
	assert_eq(piece.base_value.affix_id, &"life")
	assert_eq(piece.base_value.tier, 6)
	assert_eq(piece.affixes[0].affix_id, &"frost_damage")
	assert_eq(piece.affixes[0].roll_t, 0.25)
	assert_eq(piece.socket_count, 1)
	assert_eq(piece.origin_id, "crypt")


func test_gear_that_does_not_have_the_expected_form_is_rejected() -> void:
	var document := _save_with_gear().to_dict()
	document["meta_progression"]["gear"]["pieces"]["crafted-0"]["base"] = {"affix": "life"}

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_GEAR_AFFIXES, "gear")


func test_gear_of_an_instance_that_does_not_exist_is_rejected() -> void:
	var document := _save_with_gear("ghost-1").to_dict()

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_GEAR_AFFIXES_UNKNOWN_INSTANCE, "ghost-1"
	)


func test_gear_of_something_that_is_no_armour_or_jewellery_is_rejected() -> void:
	var document := _save_with_gear("stack-0").to_dict()

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_GEAR_AFFIXES_UNKNOWN_INSTANCE, "stack-0"
	)


func test_an_affix_the_content_does_not_know_is_rejected() -> void:
	var document := _save_with_gear().to_dict()
	document["meta_progression"]["gear"]["pieces"]["crafted-0"]["affixes"][0]["affix"] = "ghost_damage"

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_GEAR_AFFIXES, "ghost_damage")


func test_a_base_value_that_is_no_character_stat_is_rejected() -> void:
	var save_data := SaveFixture.rich_save()
	var gear := save_data.meta_progression.gear.with_piece("crafted-0", _piece(&"fire_damage"))
	var document := (
		save_data.with_meta_progression(save_data.meta_progression.with_gear(gear)).to_dict()
	)

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_GEAR_AFFIXES, "fire_damage")


func test_a_tier_that_does_not_fit_the_kind_of_affix_is_rejected() -> void:
	var document := _save_with_gear().to_dict()
	document["meta_progression"]["gear"]["pieces"]["crafted-0"]["affixes"][0]["tier"] = 0

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_GEAR_AFFIXES, "frost_damage")


func test_other_changes_keep_the_gear() -> void:
	var state := _save_with_gear().meta_progression

	assert_not_null(state.with_kill_count(5).gear.get_affixes("crafted-0"))
	assert_not_null(state.with_consumables({}).gear.get_affixes("crafted-0"))


func test_a_removed_piece_loses_its_gear_and_its_refinement() -> void:
	var refinements: Dictionary[String, ItemRefinement] = {
		"crafted-0": ItemRefinement.create({Stats.StatKey.MAX_HP: 0.1}, 1)
	}
	var state := _save_with_gear().meta_progression.with_item_refinements(refinements)
	var removed: Array[String] = ["crafted-0"]

	var after := state.without_item_data_of(removed)

	assert_null(after.gear.get_affixes("crafted-0"))
	assert_null(after.get_refinement("crafted-0"))
	assert_not_null(state.gear.get_affixes("crafted-0"), "der alte Stand bleibt")


func test_selling_a_piece_forgets_its_gear() -> void:
	var content := SaveFixture.load_content()
	var save_data := SaveFixture.rich_save()
	var gear := save_data.meta_progression.gear.with_piece("crafted-1", _piece(&"attack_damage"))
	var with_gear := save_data.with_meta_progression(save_data.meta_progression.with_gear(gear))
	var sold: Array[String] = ["crafted-1"]

	var plan := ItemSale.plan_sale(with_gear, sold, content)

	assert_true(plan.is_ok, plan.message)
	if not plan.is_ok:
		return
	var after := ItemSale.apply_sale(with_gear, plan as SalePlan)
	assert_null(after.meta_progression.gear.get_affixes("crafted-1"))


func test_both_resets_empty_the_gear() -> void:
	var config := MetaProgressionResetConfig.new()
	config.level_survives_soft_reset = true
	config.level_survives_hard_reset = true
	var state := _save_with_gear().meta_progression

	assert_eq(MetaProgressionReset.on_soft_reset(state, config).gear.pieces.size(), 0)
	assert_eq(MetaProgressionReset.on_hard_reset(state, config).gear.pieces.size(), 0)
