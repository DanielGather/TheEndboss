extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 8): Gefräßig belegt zwei Plätze – den, in dem
# das Stück steckt, und den rechts daneben. Es braucht zwei freie Plätze nebeneinander
# (RUNE_VORACIOUS_NO_SPACE); der zweite Platz nimmt keine andere Rune (RUNE_SLOT_BLOCKED). Der
# Eisenstab der Salve hat 2 Plätze.

const STAFF_ID: String = "staff-1"
const NO_QUALITIES: Dictionary[String, int] = {}

var _content: GameContent
var _holdings: ItemHoldings
var _store: CorruptedRunes


func before_all() -> void:
	_content = SaveFixture.load_content()


func before_each() -> void:
	_holdings = ItemHoldings.create_empty()
	_place(STAFF_ID, "iron_staff_volley")
	_store = CorruptedRunes.create_empty()
	_holdings = SaveFixture.holdings_with({"rune_pierce_1": 1}, _content, _holdings)


func _place(instance_id: String, item_id: String) -> void:
	var addition := _holdings.add_equipment_to_storage(
		item_id, instance_id, ErrorCodes.GRID_NO_SPACE, "", _content
	)
	assert_true(addition.is_ok, addition.message)
	_holdings = (addition as HoldingsAddition).holdings


func _add_piece(rune_id: StringName, level: int, bonus_id: StringName) -> String:
	var instance_id := _store.next_instance_id()
	_place(instance_id, CorruptedRuneItemDef.item_id_for(rune_id, level))
	_store = _store.with_new_rune(rune_id, level, bonus_id)
	return instance_id


func _insert_piece(staff_runes: StaffRunes, instance_id: String, slot_index: int) -> Outcome:
	return RuneSocketing.plan_insert_corrupted(
		_holdings, staff_runes, _store, NO_QUALITIES, STAFF_ID, instance_id, slot_index, _content
	)


func _insert_ordinary(holdings: ItemHoldings, staff_runes: StaffRunes, slot_index: int) -> Outcome:
	return RuneSocketing.plan_insert(
		holdings, staff_runes, NO_QUALITIES, STAFF_ID, "rune_pierce_1", slot_index, _content, _store
	)


func test_voracious_takes_two_free_slots() -> void:
	var piece := _add_piece(&"heavy_ember", 1, &"voracious")

	var outcome := _insert_piece(StaffRunes.create_empty(), piece, 0)

	assert_true(outcome.is_ok, outcome.message)
	var rune_set := (outcome as RuneSocketPlan).staff_runes.get_set(STAFF_ID)
	assert_eq(rune_set.get_support(0).instance_id, piece)
	assert_null(rune_set.get_support(1), "der zweite Platz bleibt ohne Eintrag")
	assert_eq(
		VoraciousSlots.get_blocked_slots(rune_set, _store, _content.runes),
		{1: 0} as Dictionary[int, int]
	)


func test_voracious_needs_the_slot_on_its_right() -> void:
	var piece := _add_piece(&"heavy_ember", 1, &"voracious")

	assert_eq(
		_insert_piece(StaffRunes.create_empty(), piece, 1).code,
		ErrorCodes.RUNE_VORACIOUS_NO_SPACE,
		"im letzten Platz fehlt der rechte"
	)
	var with_pierce := _insert_ordinary(_holdings, StaffRunes.create_empty(), 1)
	assert_true(with_pierce.is_ok, with_pierce.message)
	assert_eq(
		_insert_piece((with_pierce as RuneSocketPlan).staff_runes, piece, 0).code,
		ErrorCodes.RUNE_VORACIOUS_NO_SPACE,
		"rechts steckt schon eine Rune"
	)


func test_the_blocked_slot_takes_no_other_rune() -> void:
	var piece := _add_piece(&"heavy_ember", 1, &"voracious")
	var other := _add_piece(&"pierce", 2, &"")
	var inserted := _insert_piece(StaffRunes.create_empty(), piece, 0) as RuneSocketPlan

	var outcome := _insert_ordinary(inserted.holdings, inserted.staff_runes, 1)

	assert_eq(outcome.code, ErrorCodes.RUNE_SLOT_BLOCKED)
	var corrupted := RuneSocketing.plan_insert_corrupted(
		inserted.holdings, inserted.staff_runes, _store, NO_QUALITIES, STAFF_ID, other, 1, _content
	)
	assert_eq(corrupted.code, ErrorCodes.RUNE_SLOT_BLOCKED)


func test_removing_voracious_frees_both_slots() -> void:
	var piece := _add_piece(&"heavy_ember", 1, &"voracious")
	var inserted := _insert_piece(StaffRunes.create_empty(), piece, 0) as RuneSocketPlan
	var removed := (
		RuneSocketing.plan_remove(inserted.holdings, inserted.staff_runes, STAFF_ID, 0, _content)
		as RuneSocketPlan
	)

	var outcome := _insert_ordinary(removed.holdings, removed.staff_runes, 1)

	assert_true(outcome.is_ok, outcome.message)


func test_other_pieces_take_one_slot() -> void:
	var piece := _add_piece(&"heavy_ember", 1, &"glass_core")
	var inserted := _insert_piece(StaffRunes.create_empty(), piece, 0) as RuneSocketPlan

	assert_true(_insert_ordinary(inserted.holdings, inserted.staff_runes, 1).is_ok)
