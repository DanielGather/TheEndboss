extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen, Daniel 22.11.2026, Variante A): Sockel nur noch an Kopf,
# Schultern, Halskette und Ring. Alle anderen Ausrüstungsarten und Rahmen haben keinen. Zahlen aus
# der echten `SocketConfig`: 1 Sockel, ab Meisterwerk 2.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const TIER := ItemQuality.Tier

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _count(item_id: String, tier: ItemQuality.Tier = TIER.NORMAL) -> int:
	return SocketRules.count_for(content.get_item(item_id), tier, content.socket_config)


func test_head_shoulders_neck_and_ring_have_sockets() -> void:
	for item_id: String in ["iron_hat", "iron_shoulders", "copper_necklace", "copper_ring"]:
		assert_eq(_count(item_id), 1, item_id)
	assert_eq(_count("warlock_helm", TIER.MASTERWORK), 2)
	assert_eq(_count("copper_ring", TIER.ARTWORK), 2)


func test_hands_chest_legs_feet_and_frames_have_none() -> void:
	for item_id: String in [
		"copper_gloves",
		"warlock_chestplate",
		"copper_legs",
		"copper_boots",
		"copper_wedge_frame",
	]:
		assert_eq(_count(item_id, TIER.MASTERWORK), 0, item_id)


func test_a_fixed_count_on_the_item_still_wins() -> void:
	var gloves := (content.get_item("copper_gloves") as GridEquipmentItemDef).duplicate()
	gloves.socket_override = 2

	assert_eq(SocketRules.count_for(gloves, TIER.NORMAL, content.socket_config), 2)


func test_the_config_refuses_unset_as_slot() -> void:
	var config := SocketConfig.new()
	config.socket_slots.append(GridEquipmentItemDef.EquipmentSlot.UNSET)

	assert_string_contains(" ".join(config.validate()), "socket_slots")


func test_unfit_relics_go_to_the_waiting_finds_and_fitting_ones_stay() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("gloves-1", "copper_gloves", 0, 0, 0),
		GridItemEntry.create("ring-1", "copper_ring", 4, 0, 0),
	]
	var holdings := ItemHoldings.create([] as Array[GridItemEntry], storage)
	var on_gloves: Array[MintedRelic] = [
		MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))
	]
	var on_ring: Array[MintedRelic] = [
		MintedRelic.create("glutsplitter", PackedFloat32Array([0.9]))
	]
	var relics := RelicHoldings.create_empty().with_sockets("gloves-1", on_gloves).with_sockets(
		"ring-1", on_ring
	)

	var released := RelicSocketCleanup.release_unfit(
		holdings, {} as Dictionary[String, int], relics, content
	)

	assert_eq(released.get_sockets("gloves-1").size(), 0)
	assert_eq(released.get_sockets("ring-1").size(), 1)
	assert_eq(released.pending.size(), 1)
	assert_almost_eq(released.pending[0].rolls_t[0], 0.4, 0.0001, "das Relikt der Handschuhe")


func test_when_everything_fits_the_relics_stay_the_same_object() -> void:
	var storage: Array[GridItemEntry] = [GridItemEntry.create("ring-1", "copper_ring", 0, 0, 0)]
	var on_ring: Array[MintedRelic] = [
		MintedRelic.create("glutsplitter", PackedFloat32Array([0.9]))
	]
	var relics := RelicHoldings.create_empty().with_sockets("ring-1", on_ring)

	var released := RelicSocketCleanup.release_unfit(
		ItemHoldings.create([] as Array[GridItemEntry], storage),
		{} as Dictionary[String, int],
		relics,
		content
	)

	assert_same(released, relics)
