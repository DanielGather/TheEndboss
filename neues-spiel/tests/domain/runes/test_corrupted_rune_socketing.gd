extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.6, Etappe 5): eine verderbte Rune (Einzelstück) in einen
# Stab einsetzen, herausnehmen und tauschen (`RuneSocketing`). Das Stück behält dabei seine
# Instanz-ID; seine Daten bleiben in `CorruptedRunes`, egal ob es im Lager oder im Stab liegt. Der
# Eisenstab der Salve hat 2 Plätze, der Stab der Resonanz auch, und dort darf dieselbe Rune zweimal
# stecken.

const STAFF_ID: String = "staff-1"
const RESONANCE_ID: String = "staff-2"
const NO_QUALITIES: Dictionary[String, int] = {}

var _content: GameContent
var _holdings: ItemHoldings
var _store: CorruptedRunes


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_holdings = ItemHoldings.create_empty()
	_place(STAFF_ID, "iron_staff_volley")
	_place(RESONANCE_ID, "iron_staff_resonance")
	_store = CorruptedRunes.create_empty()


func _place(instance_id: String, item_id: String) -> void:
	var addition := _holdings.add_equipment_to_storage(
		item_id, instance_id, ErrorCodes.GRID_NO_SPACE, "", _content
	)
	assert_true(addition.is_ok, addition.message)
	_holdings = (addition as HoldingsAddition).holdings


## Legt ein neues Stück dieser Rune ins Lager und gibt seine Instanz-ID zurück.
func _add_piece(rune_id: StringName, level: int) -> String:
	var instance_id := _store.next_instance_id()
	_place(instance_id, CorruptedRuneItemDef.item_id_for(rune_id, level))
	_store = _store.with_new_rune(rune_id, level)
	return instance_id


func _insert(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	staff_id: String,
	instance_id: String,
	slot_index: int
) -> Outcome:
	return RuneSocketing.plan_insert_corrupted(
		holdings, staff_runes, _store, NO_QUALITIES, staff_id, instance_id, slot_index, _content
	)


func _inserted(staff_id: String, instance_id: String, slot_index: int) -> RuneSocketPlan:
	var outcome := _insert(_holdings, StaffRunes.create_empty(), staff_id, instance_id, slot_index)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as RuneSocketPlan


func test_a_piece_moves_from_the_storage_into_a_slot_with_its_instance_id() -> void:
	var piece := _add_piece(&"pierce", 4)

	var plan := _inserted(STAFF_ID, piece, 1)

	assert_false(plan.holdings.has_instance(piece), "das Stück hat das Lager verlassen")
	var socketed := plan.staff_runes.get_set(STAFF_ID).get_support(1)
	assert_eq(socketed.instance_id, piece)
	assert_eq(socketed.rune_id, &"pierce")
	assert_eq(socketed.level, 4)
	assert_true(socketed.is_corrupted())
	assert_true(_holdings.has_instance(piece), "der Eingang bleibt unverändert")


func test_removing_the_piece_brings_the_same_instance_back_to_the_storage() -> void:
	var piece := _add_piece(&"burst", 2)
	var inserted := _inserted(STAFF_ID, piece, 0)

	var outcome := RuneSocketing.plan_remove(
		inserted.holdings, inserted.staff_runes, STAFF_ID, 0, _content
	)

	assert_true(outcome.is_ok, outcome.message)
	var removed := outcome as RuneSocketPlan
	var entry := removed.holdings.find_entry(piece)
	assert_not_null(entry)
	assert_eq(entry.item_id, "corrupted_rune_burst_2")
	assert_eq(removed.holdings.find_container_id(piece), ContainerIds.STORAGE)
	assert_null(removed.staff_runes.get_set(STAFF_ID).get_support(0))
	assert_eq(removed.holdings.count_of("rune_burst_2"), 0, "kein gewöhnlicher Stapel")


func test_without_room_in_the_storage_the_piece_stays_in_the_staff() -> void:
	var piece := _add_piece(&"burst", 2)
	var inserted := _inserted(STAFF_ID, piece, 0)
	var full := SaveFixture.with_no_room(
		SaveData.create_new(_content).with_holdings(inserted.holdings), _content
	)
	var storage: Array[GridItemEntry] = full.storage_grid.duplicate()
	storage.append(inserted.holdings.find_entry(STAFF_ID))
	var full_holdings := inserted.holdings.with_storage_grid(storage)

	var outcome := RuneSocketing.plan_remove(
		full_holdings, inserted.staff_runes, STAFF_ID, 0, _content
	)

	assert_eq(outcome.code, ErrorCodes.RUNE_NO_STORAGE_SPACE)


func test_a_piece_swaps_with_an_ordinary_rune_in_both_directions() -> void:
	var piece := _add_piece(&"pierce", 3)
	_holdings = SaveFixture.holdings_with({"rune_pierce_1": 1}, _content, _holdings)
	var ordinary := RuneSocketing.plan_insert(
		_holdings, StaffRunes.create_empty(), NO_QUALITIES, STAFF_ID, "rune_pierce_1", 0, _content
	)
	assert_true(ordinary.is_ok, ordinary.message)
	var with_ordinary := ordinary as RuneSocketPlan

	var to_piece := RuneSocketing.plan_swap_corrupted(
		with_ordinary.holdings,
		with_ordinary.staff_runes,
		_store,
		NO_QUALITIES,
		STAFF_ID,
		piece,
		0,
		_content
	)
	assert_true(to_piece.is_ok, to_piece.message)
	var swapped := to_piece as RuneSocketPlan
	assert_eq(swapped.staff_runes.get_set(STAFF_ID).get_support(0).instance_id, piece)
	assert_eq(swapped.holdings.count_of("rune_pierce_1"), 1, "die gewöhnliche Rune ist zurück")

	var back := RuneSocketing.plan_swap(
		swapped.holdings, swapped.staff_runes, NO_QUALITIES, STAFF_ID, "rune_pierce_1", 0, _content
	)
	assert_true(back.is_ok, back.message)
	var swapped_back := back as RuneSocketPlan
	assert_eq(swapped_back.staff_runes.get_set(STAFF_ID).get_support(0).instance_id, "")
	assert_eq(swapped_back.holdings.find_entry(piece).item_id, "corrupted_rune_pierce_3")


func test_an_unknown_piece_and_the_skill_slot_are_refused() -> void:
	var piece := _add_piece(&"pierce", 3)
	var empty := StaffRunes.create_empty()

	assert_eq(_insert(_holdings, empty, STAFF_ID, "nope", 0).code, ErrorCodes.RUNE_NOT_OWNED)
	assert_eq(_insert(_holdings, empty, STAFF_ID, STAFF_ID, 0).code, ErrorCodes.RUNE_NOT_OWNED)
	_store = _store.without_rune(piece)
	assert_eq(
		_insert(_holdings, empty, STAFF_ID, piece, 0).code,
		ErrorCodes.RUNE_NOT_OWNED,
		"ohne Daten kein Stück"
	)
	var second := _add_piece(&"pierce", 3)
	assert_eq(
		_insert(_holdings, empty, STAFF_ID, second, RuneSocketing.SKILL_SLOT).code,
		ErrorCodes.RUNE_WRONG_KIND
	)
	assert_eq(_insert(_holdings, empty, "nope", second, 0).code, ErrorCodes.RUNE_UNKNOWN_STAFF)


func test_the_same_rune_fits_twice_only_in_the_resonance_staff() -> void:
	var first := _add_piece(&"pierce", 3)
	var second := _add_piece(&"pierce", 2)

	var in_volley := _inserted(STAFF_ID, first, 0)
	assert_eq(
		_insert(in_volley.holdings, in_volley.staff_runes, STAFF_ID, second, 1).code,
		ErrorCodes.RUNE_DUPLICATE_SUPPORT
	)

	var in_resonance := _inserted(RESONANCE_ID, first, 0)
	var both := _insert(in_resonance.holdings, in_resonance.staff_runes, RESONANCE_ID, second, 1)
	assert_true(both.is_ok, both.message)


func test_the_loadout_carries_the_piece_and_its_level() -> void:
	var piece := _add_piece(&"pierce", 4)
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pierce", 4, piece)}
	var rune_set := StaffRuneSet.create(&"fireball", supports)
	var mentor := _content.get_item("copper_staff") as StaffItemDef

	var with_store := (
		StaffLoadout.build(mentor, ItemQuality.Tier.NORMAL, rune_set, _content, "", _store)
		as StaffLoadout
	)
	var without_store := (
		StaffLoadout.build(mentor, ItemQuality.Tier.NORMAL, rune_set, _content) as StaffLoadout
	)

	assert_eq(with_store.runes[0].corrupted, _store.get_rune(piece))
	assert_eq(with_store.runes[0].socketed_level, 4)
	assert_eq(with_store.runes[0].level, 5, "Stufe 4 im Stab des Lehrmeisters wirkt als Stufe 5")
	assert_null(without_store.runes[0].corrupted)


func test_the_piece_stays_with_its_staff_when_another_staff_becomes_active() -> void:
	var piece := _add_piece(&"pierce", 3)
	var inserted := _inserted(STAFF_ID, piece, 0)
	var staff_runes := (
		inserted
		. staff_runes
		. with_set(STAFF_ID, inserted.staff_runes.get_set(STAFF_ID).with_skill(&"fireball"))
		. with_set(RESONANCE_ID, StaffRuneSet.create(&"fireball"))
	)

	var volley_active := _loadout_with_active(inserted.holdings, staff_runes, STAFF_ID)
	var resonance_active := _loadout_with_active(inserted.holdings, staff_runes, RESONANCE_ID)

	assert_eq(volley_active.runes.size(), 1)
	assert_eq(volley_active.runes[0].corrupted.instance_id, piece)
	assert_eq(resonance_active.runes.size(), 0, "der andere Stab hat das Stück nicht")
	assert_eq(staff_runes.get_set(STAFF_ID).get_support(0).instance_id, piece)


## Der Aufbau, wenn dieser Stab im aktiven Raster liegt (die anderen bleiben im Lager).
func _loadout_with_active(
	holdings: ItemHoldings, staff_runes: StaffRunes, staff_id: String
) -> StaffLoadout:
	var entry := holdings.find_entry(staff_id)
	var active: Array[GridItemEntry] = [GridItemEntry.create(staff_id, entry.item_id, 0, 0, 0)]
	var moved := holdings.without_instance(staff_id).with_active_grid(active)
	var outcome := StaffLoadout.from_active_grid(moved, staff_runes, NO_QUALITIES, _content, _store)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func test_a_piece_in_an_ore_bag_goes_into_the_staff_with_its_instance_id() -> void:
	_place("bag-1", "bag_ore")
	var piece := _store.next_instance_id()
	var bag_entries: Array[GridItemEntry] = [
		GridItemEntry.create(piece, CorruptedRuneItemDef.item_id_for(&"pierce", 3), 0, 0, 0)
	]
	_holdings = _holdings.with_bag_entries("bag-1", bag_entries)
	_store = _store.with_new_rune(&"pierce", 3)

	var plan := _inserted(STAFF_ID, piece, 0)

	assert_eq(_holdings.find_container_id(piece), "bag-1", "das Stück lag in der Tasche")
	assert_false(plan.holdings.has_instance(piece))
	assert_eq(plan.staff_runes.get_set(STAFF_ID).get_support(0).instance_id, piece)
