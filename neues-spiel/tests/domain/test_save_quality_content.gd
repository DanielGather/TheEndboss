extends SaveReaderTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 6, Etappe 2): die Prüfung der Qualitätsdaten gegen
# den Inhalt beim Laden (`SaveContentCheck`). Jeder Ablehnungsfall ein Test. Grundlage ist ein
# gültiger Spielstand mit einem Kunstwerk-Ring `debug-0` (Zwillingsfeuer) im Lager.

const TIER := ItemQuality.Tier


func _document() -> Dictionary:
	var base_save := SaveFixture.rich_save()
	var storage: Array[GridItemEntry] = base_save.storage_grid.duplicate()
	storage.append(SaveFixture.entry("debug-0", "copper_ring", 6, 0))
	storage.append(SaveFixture.entry("debug-1", "copper_setting_frame", 0, 3))
	var qualities: Dictionary[String, int] = {"debug-0": TIER.ARTWORK}
	var effects: Dictionary[String, String] = {"debug-0": "twin_fire"}
	var pity: Dictionary[Skills.SkillType, int] = {}
	return (
		base_save.with_storage_grid(storage).with_quality_data(qualities, effects, pity).to_dict()
	)


func test_a_valid_artwork_ring_loads() -> void:
	var save_data := assert_loaded(read_document(_document()))

	assert_eq(save_data.item_qualities["debug-0"], TIER.ARTWORK)
	assert_eq(save_data.item_artwork_effects["debug-0"], "twin_fire")


func test_every_effect_of_the_pool_is_accepted() -> void:
	for effect_id: String in [
		"twin_fire", "ember_core", "spark_shield", "crit_ember", "phoenix_feather", "melting_point"
	]:
		var document := _document()
		document["item_artwork_effects"] = {"debug-0": effect_id}

		assert_loaded(read_document(document))


func test_an_unknown_quality_tier_is_rejected() -> void:
	var document := _document()
	document["item_qualities"] = {"debug-0": 9}

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_ITEM_QUALITIES, "debug-0")


func test_a_negative_quality_tier_is_rejected() -> void:
	var document := _document()
	document["item_qualities"] = {"debug-0": -1}

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_ITEM_QUALITIES, "debug-0")


func test_a_quality_for_an_unknown_instance_is_rejected() -> void:
	var document := _document()
	document["item_qualities"] = {"debug-0": TIER.ARTWORK, "crafted-99": TIER.GOOD}

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE, "crafted-99"
	)


func test_a_quality_on_a_frame_is_rejected() -> void:
	var document := _document()
	document["item_qualities"] = {"debug-0": TIER.ARTWORK, "debug-1": TIER.GOOD}

	assert_rejected(read_document(document), ErrorCodes.SAVE_ITEM_QUALITY_NOT_ALLOWED, "debug-1")


# Behoben (19.11.2026): Höhere Boss-Stufen geben ihre Beute in einer Qualität (PRD Balancing-
# Leiter 7.3); die Prüfung lehnte das noch ab, und Daniels Spielstand ließ sich nicht mehr laden
# („item_qualities: "boss-loot-2" (warlock_boots) darf keine Qualität haben“).
func test_a_quality_on_a_boss_item_loads() -> void:
	var document := _document()
	document["item_qualities"] = {"debug-0": TIER.ARTWORK, "boss-loot-0": TIER.FINE}

	var save_data := assert_loaded(read_document(document))

	assert_eq(save_data.item_qualities["boss-loot-0"], TIER.FINE)


func test_an_unknown_effect_id_is_rejected() -> void:
	var document := _document()
	document["item_artwork_effects"] = {"debug-0": "blitzschlag"}

	assert_rejected(read_document(document), ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT, "blitzschlag")


func test_an_effect_for_an_unknown_instance_is_rejected() -> void:
	var document := _document()
	document["item_artwork_effects"] = {"debug-0": "twin_fire", "crafted-99": "ember_core"}

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE, "crafted-99"
	)


func test_an_effect_on_an_instance_that_is_not_an_artwork_is_rejected() -> void:
	var document := _document()
	document["item_qualities"] = {"debug-0": TIER.MASTERWORK}

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK, "debug-0"
	)


func test_an_effect_on_an_instance_without_any_quality_is_rejected() -> void:
	var document := _document()
	document["item_qualities"] = {}

	assert_rejected(
		read_document(document), ErrorCodes.SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK, "debug-0"
	)
