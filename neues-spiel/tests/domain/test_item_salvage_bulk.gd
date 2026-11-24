extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.4, Etappe 4): `ItemSalvage.find_bulk_candidates`. Lager:
# hat-1 (0,0), hat-2 (2,0), boss-1 (4,0), ring-1 (6,0); aktives Raster: hat-a. Dazu Taschen, nie
# das aktive Raster und nie die Fächer einer Station.

const TIER := ItemQuality.Tier
const ALL_KINDS: Array[ItemCategory.Kind] = [
	ItemCategory.Kind.GEAR, ItemCategory.Kind.JEWEL, ItemCategory.Kind.FRAME
]


func _content() -> GameContent:
	var content := ContentFixture.build_content()
	content.items.append_array(
		[ContentFixture.build_equipment("test_ring"), ContentFixture.build_equipment("boss_hat")]
	)
	return content


func _state(qualities: Dictionary[String, int] = {}) -> CraftingState:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("hat-1", "iron_hat", 0, 0, 0),
		GridItemEntry.create("hat-2", "iron_hat", 2, 0, 0),
		GridItemEntry.create("boss-1", "boss_hat", 4, 0, 0),
		GridItemEntry.create("ring-1", "test_ring", 6, 0, 0),
	]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "iron_hat", 0, 0, 0)]
	return CraftingState.create(
		SkillSet.create_initial(),
		ItemHoldings.create(active, storage),
		AccountStats.create_empty(),
		qualities
	)


func _ids(raw_ids: Array) -> Array[String]:
	var typed_ids: Array[String] = []
	typed_ids.assign(raw_ids)
	return typed_ids


func _bulk(
	state: CraftingState,
	max_tier: ItemQuality.Tier = TIER.GOOD,
	include_upgraded: bool = false,
	item_upgrades: Dictionary[String, int] = {},
	relics: RelicHoldings = RelicHoldings.create_empty()
) -> Array[String]:
	return ItemSalvage.find_bulk_candidates(
		state, item_upgrades, relics, max_tier, include_upgraded, ALL_KINDS, _content()
	)


func test_bulk_takes_the_storage_up_to_good_and_never_the_active_grid() -> void:
	var state := _state({"hat-2": TIER.FINE, "ring-1": TIER.GOOD})

	assert_eq(_bulk(state), _ids(["hat-1", "boss-1", "ring-1"]))


func test_bulk_up_to_fine_takes_fine_items_too() -> void:
	var state := _state({"hat-2": TIER.FINE})

	assert_eq(_bulk(state, TIER.FINE), _ids(["hat-1", "hat-2", "boss-1", "ring-1"]))


# Geändert (Daniel 24.11.2026): Bis Kunstwerk wählbar, dann ist alles dabei.
func test_bulk_takes_masterworks_and_artworks_only_up_to_the_chosen_tier() -> void:
	var state := _state({"hat-1": TIER.MASTERWORK, "hat-2": TIER.ARTWORK})

	assert_eq(_bulk(state, TIER.FINE), _ids(["boss-1", "ring-1"]))
	assert_eq(_bulk(state, TIER.MASTERWORK), _ids(["hat-1", "boss-1", "ring-1"]))
	assert_eq(_bulk(state, TIER.ARTWORK), _ids(["hat-1", "hat-2", "boss-1", "ring-1"]))


func test_upgraded_items_only_with_the_checkbox() -> void:
	var state := _state()
	var upgrades: Dictionary[String, int] = {"hat-1": 1}

	assert_eq(_bulk(state, TIER.GOOD, false, upgrades), _ids(["hat-2", "boss-1", "ring-1"]))
	assert_eq(_bulk(state, TIER.GOOD, true, upgrades), _ids(["hat-1", "hat-2", "boss-1", "ring-1"]))


func test_items_with_a_minted_relic_are_never_taken() -> void:
	var minted: Array[MintedRelic] = [MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))]
	var relics := RelicHoldings.create_empty().with_sockets("hat-2", minted)

	assert_eq(_bulk(_state(), TIER.GOOD, true, {}, relics), _ids(["hat-1", "boss-1", "ring-1"]))


func test_bags_count_but_station_compartments_do_not() -> void:
	var holdings := (
		_state()
		. holdings
		. with_bag_entries("bag-1", [GridItemEntry.create("hat-b", "iron_hat", 0, 0, 0)])
		. with_bag_entries(
			ContainerIds.of_compartment("forge-1", "output"),
			[GridItemEntry.create("hat-f", "iron_hat", 0, 0, 0)]
		)
	)
	var state := CraftingState.create(
		SkillSet.create_initial(), holdings, AccountStats.create_empty()
	)

	assert_eq(_bulk(state), _ids(["hat-1", "hat-2", "boss-1", "ring-1", "hat-b"]))
