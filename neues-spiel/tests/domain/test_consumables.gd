extends SaveReaderTestCase

# PRD_Verbrauchsgueter_Verbannen 4: Würfelmarke, Bannsiegel und Startfunke (Werte des PRD), der Bau
# der `RunModifiers` aus den eingesetzten (höchstens `max_per_run`), der Bestand (höchstens
# `max_stack`, der Rest verfällt; Verbrauch nie unter 0) und der Spielstand (Schema 19: Migration,
# Speichern und Laden, unbekannte ID abgelehnt).

const CATALOG_PATH: String = "res://src/config/consumables/consumable_catalog.tres"

var _catalog: ConsumableCatalog


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as ConsumableCatalog


func test_the_three_consumables_of_the_prd() -> void:
	var values: Array = []
	for consumable in _catalog.consumables:
		values.append(
			[
				consumable.id,
				consumable.max_per_run,
				consumable.extra_rerolls,
				consumable.extra_banishes,
				consumable.start_level_ups
			]
		)
	assert_eq(
		values,
		[
			["wuerfelmarke", 3, 1, 0, 0],
			["bannsiegel", 3, 0, 1, 0],
			["startfunke", 1, 0, 0, 1],
		]
	)
	assert_eq(_catalog.get_consumable("wuerfelmarke").describe(), "+1 Reroll in diesem Lauf.")
	assert_eq(_catalog.max_stack, 99)
	assert_eq(_catalog.validate(), [] as Array[String])
	var content := load("res://src/config/game_content.tres") as GameContent
	assert_eq(content.consumables.resource_path, CATALOG_PATH)


func test_exactly_one_effect_is_required() -> void:
	var consumable := ConsumableDef.new()
	consumable.id = "x"
	consumable.display_name = "X"
	consumable.extra_rerolls = 1
	consumable.extra_banishes = 1

	assert_has(consumable.validate(), "Genau eine Wirkung muss größer als 0 sein (sind 2).")


func test_an_id_in_both_catalogs_is_reported() -> void:
	var content := SaveFixture.load_content().duplicate() as GameContent
	content.consumables = _catalog.duplicate() as ConsumableCatalog
	var twin := _catalog.consumables[0].duplicate() as ConsumableDef
	twin.id = "ingot_copper"
	content.consumables.consumables = [twin] as Array[ConsumableDef]

	assert_has(
		content.validate(),
		'consumables: "ingot_copper" ist zugleich ein Item (eine ID gehört in einen Katalog).'
	)


func test_the_modifiers_add_up_and_respect_max_per_run() -> void:
	var used: Dictionary[String, int] = {"wuerfelmarke": 5, "bannsiegel": 2, "startfunke": 1}

	var modifiers := RunModifiersBuilder.build(used, _catalog)

	assert_eq(
		[modifiers.extra_rerolls, modifiers.extra_banishes, modifiers.start_level_ups], [3, 2, 1]
	)
	var neutral := RunModifiersBuilder.build({}, _catalog)
	assert_eq([neutral.extra_rerolls, neutral.extra_banishes, neutral.start_level_ups], [0, 0, 0])


func test_the_choice_is_clamped_to_stock_and_max_per_run() -> void:
	var wanted: Dictionary[String, int] = {"wuerfelmarke": 3, "bannsiegel": 3, "startfunke": 2}
	var stock: Dictionary[String, int] = {"wuerfelmarke": 1, "startfunke": 5}

	assert_eq(
		RunModifiersBuilder.clamp_to_stock(wanted, stock, _catalog),
		{"wuerfelmarke": 1, "startfunke": 1} as Dictionary[String, int]
	)


func test_the_stock_splits_off_consumables_caps_and_never_goes_below_zero() -> void:
	var loot: Dictionary[String, int] = {"ingot_copper": 4, "bannsiegel": 2}
	var materials: Dictionary[String, int] = {}

	var gains := ConsumableStock.split_off(loot, _catalog, materials)
	var booking := ConsumableStock.add(
		{"bannsiegel": 98} as Dictionary[String, int], gains, _catalog
	)

	assert_eq(materials, {"ingot_copper": 4} as Dictionary[String, int])
	assert_eq(booking.stock, {"bannsiegel": 99} as Dictionary[String, int])
	assert_eq(booking.lost, {"bannsiegel": 1} as Dictionary[String, int])
	var used: Dictionary[String, int] = {"bannsiegel": 120}
	assert_eq(ConsumableStock.take(booking.stock, used), {} as Dictionary[String, int])


func test_a_version_18_document_starts_without_consumables() -> void:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 18
	(document["meta_progression"] as Dictionary).erase("consumables")
	(document["meta_progression"] as Dictionary).erase("first_consumable_found")

	var loaded := assert_loaded(read_document(document))

	assert_eq(loaded.meta_progression.consumables, {} as Dictionary[String, int])
	assert_false(loaded.meta_progression.first_consumable_found)


func test_the_stock_survives_saving_and_loading() -> void:
	var meta := SaveFixture.rich_save().meta_progression.with_consumables(
		{"wuerfelmarke": 4} as Dictionary[String, int]
	)
	var save_data := SaveFixture.rich_save().with_meta_progression(
		meta.with_first_consumable_found()
	)

	var loaded := assert_loaded(read_document(save_data.to_dict()))

	assert_eq(loaded.meta_progression.consumables, {"wuerfelmarke": 4} as Dictionary[String, int])
	assert_true(loaded.meta_progression.first_consumable_found)


func test_an_unknown_consumable_is_rejected() -> void:
	var document := SaveFixture.rich_document()
	document["meta_progression"]["consumables"] = {"zaubertrank": 1}

	assert_rejected(read_document(document), ErrorCodes.SAVE_UNKNOWN_CONSUMABLE, "zaubertrank")


func test_both_resets_empty_the_stock() -> void:
	var config := MetaProgressionResetConfig.new()
	var state := MetaProgressionState.create(5).with_consumables(
		{"startfunke": 1} as Dictionary[String, int]
	)

	assert_eq(MetaProgressionReset.on_soft_reset(state, config).consumables.size(), 0)
	assert_eq(MetaProgressionReset.on_hard_reset(state, config).consumables.size(), 0)
	assert_eq(MetaProgressionReset.on_soft_reset(state, config).total_kill_count, 5)


# PRD GUI-Untermenüs P8: Die eingeklappte Vorbereitung nennt, wie viele eingesetzt sind.


func test_the_planned_summary_needs_its_placeholder() -> void:
	assert_eq(_catalog.planned_summary_format.format({"count": "2"}), " · 2 eingesetzt")
	var broken := _catalog.duplicate() as ConsumableCatalog
	broken.planned_summary_format = " eingesetzt"

	assert_string_contains(" ".join(broken.validate()), "planned_summary_format")
