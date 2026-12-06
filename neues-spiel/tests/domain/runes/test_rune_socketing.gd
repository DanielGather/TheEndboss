extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.2, Etappe 2): Runen in einen Stab einsetzen und herausnehmen
# (`RuneSocketing`), mit jedem Fehlercode, dazu `StaffRunes` als Dokument. Der Eisenstab der
# Salve hat 2 Plätze für Unterstützungs-Runen (PRD 4.3).

const STAFF_ID: String = "staff-1"
const NO_QUALITIES: Dictionary[String, int] = {}

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _holdings(runes: Dictionary[String, int]) -> ItemHoldings:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(STAFF_ID, "iron_staff_volley", 0, 0, 0),
		GridItemEntry.create("hat-1", "gear_head", 2, 0, 0),
	]
	return SaveFixture.holdings_with(runes, _content, ItemHoldings.create([], storage))


func _insert(
	holdings: ItemHoldings, staff_runes: StaffRunes, rune_item_id: String, slot_index: int
) -> Outcome:
	return RuneSocketing.plan_insert(
		holdings, staff_runes, NO_QUALITIES, STAFF_ID, rune_item_id, slot_index, _content
	)


func _inserted(
	holdings: ItemHoldings, staff_runes: StaffRunes, rune_item_id: String, slot_index: int
) -> RuneSocketPlan:
	var outcome := _insert(holdings, staff_runes, rune_item_id, slot_index)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as RuneSocketPlan


func test_a_support_rune_moves_from_the_storage_into_a_free_slot() -> void:
	var holdings := _holdings({"rune_pierce_2": 2})

	var plan := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_2", 1)

	assert_eq(plan.holdings.count_of("rune_pierce_2"), 1)
	var rune := plan.staff_runes.get_set(STAFF_ID).get_support(1)
	assert_eq(rune.rune_id, &"pierce")
	assert_eq(rune.level, 2)
	assert_null(plan.staff_runes.get_set(STAFF_ID).get_support(0))
	assert_eq(holdings.count_of("rune_pierce_2"), 2, "der Eingang bleibt unverändert")


func test_the_skill_rune_goes_into_the_skill_slot() -> void:
	var holdings := _holdings({"skill_rune_fireball": 1})

	var plan := _inserted(
		holdings, StaffRunes.create_empty(), "skill_rune_fireball", RuneSocketing.SKILL_SLOT
	)

	assert_eq(plan.staff_runes.get_set(STAFF_ID).skill_rune_id, &"fireball")
	assert_eq(plan.holdings.count_of("skill_rune_fireball"), 0)


func test_a_rune_of_the_wrong_kind_is_refused() -> void:
	var holdings := _holdings({"skill_rune_fireball": 1, "rune_pierce_1": 1})
	var empty := StaffRunes.create_empty()

	assert_eq(_insert(holdings, empty, "skill_rune_fireball", 0).code, ErrorCodes.RUNE_WRONG_KIND)
	assert_eq(
		_insert(holdings, empty, "rune_pierce_1", RuneSocketing.SKILL_SLOT).code,
		ErrorCodes.RUNE_WRONG_KIND
	)


func test_an_occupied_slot_is_refused() -> void:
	var holdings := _holdings({"rune_pierce_1": 1, "rune_burst_1": 1, "skill_rune_fireball": 2})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 0)
	var with_skill := _inserted(
		first.holdings, first.staff_runes, "skill_rune_fireball", RuneSocketing.SKILL_SLOT
	)

	assert_eq(
		_insert(with_skill.holdings, with_skill.staff_runes, "rune_burst_1", 0).code,
		ErrorCodes.RUNE_SLOT_OCCUPIED
	)
	assert_eq(
		(
			_insert(
				with_skill.holdings,
				with_skill.staff_runes,
				"skill_rune_fireball",
				RuneSocketing.SKILL_SLOT
			)
			. code
		),
		ErrorCodes.RUNE_SLOT_OCCUPIED
	)


func test_the_same_support_rune_fits_only_once_whatever_its_level() -> void:
	var holdings := _holdings({"rune_pierce_1": 1, "rune_pierce_3": 1})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 0)

	var second := _insert(first.holdings, first.staff_runes, "rune_pierce_3", 1)

	assert_eq(second.code, ErrorCodes.RUNE_DUPLICATE_SUPPORT)


func test_a_slot_the_staff_does_not_have_is_refused() -> void:
	var holdings := _holdings({"rune_pierce_1": 1})
	var empty := StaffRunes.create_empty()

	assert_eq(_insert(holdings, empty, "rune_pierce_1", 2).code, ErrorCodes.RUNE_UNKNOWN_SLOT)
	# -2 und -3 sind seit PRD Zauber2 Etappe 9 Bindungs- und Auslöser-Platz.
	assert_eq(_insert(holdings, empty, "rune_pierce_1", -4).code, ErrorCodes.RUNE_UNKNOWN_SLOT)


func test_a_masterwork_staff_has_one_more_slot() -> void:
	var holdings := _holdings({"rune_pierce_1": 1})
	var qualities: Dictionary[String, int] = {STAFF_ID: ItemQuality.Tier.MASTERWORK}

	var outcome := RuneSocketing.plan_insert(
		holdings, StaffRunes.create_empty(), qualities, STAFF_ID, "rune_pierce_1", 2, _content
	)

	assert_true(outcome.is_ok, outcome.message)


func test_only_a_staff_takes_runes_and_only_owned_runes_fit() -> void:
	var holdings := _holdings({"rune_pierce_1": 1})
	var empty := StaffRunes.create_empty()

	var not_a_staff := RuneSocketing.plan_insert(
		holdings, empty, NO_QUALITIES, "hat-1", "rune_pierce_1", 0, _content
	)
	var nothing := RuneSocketing.plan_insert(
		holdings, empty, NO_QUALITIES, "nope", "rune_pierce_1", 0, _content
	)

	assert_eq(not_a_staff.code, ErrorCodes.RUNE_UNKNOWN_STAFF)
	assert_eq(nothing.code, ErrorCodes.RUNE_UNKNOWN_STAFF)
	assert_eq(_insert(holdings, empty, "rune_burst_1", 0).code, ErrorCodes.RUNE_NOT_OWNED)
	assert_eq(_insert(holdings, empty, "gear_head", 0).code, ErrorCodes.RUNE_NOT_OWNED)


func test_a_removed_rune_returns_to_the_storage() -> void:
	var holdings := _holdings({"rune_pierce_2": 1, "skill_rune_fireball": 1})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_2", 0)
	var both := _inserted(
		first.holdings, first.staff_runes, "skill_rune_fireball", RuneSocketing.SKILL_SLOT
	)

	var removed := (
		RuneSocketing.plan_remove(both.holdings, both.staff_runes, STAFF_ID, 0, _content)
		as RuneSocketPlan
	)
	var removed_skill := (
		RuneSocketing.plan_remove(
			removed.holdings, removed.staff_runes, STAFF_ID, RuneSocketing.SKILL_SLOT, _content
		)
		as RuneSocketPlan
	)

	assert_eq(removed.holdings.count_of("rune_pierce_2"), 1)
	assert_null(removed.staff_runes.get_set(STAFF_ID).get_support(0))
	assert_eq(removed_skill.holdings.count_of("skill_rune_fireball"), 1)
	assert_true(removed_skill.staff_runes.get_set(STAFF_ID).is_empty())
	assert_false(removed_skill.staff_runes.has_runes(STAFF_ID))


func test_an_empty_slot_cannot_be_emptied() -> void:
	var outcome := RuneSocketing.plan_remove(
		_holdings({}), StaffRunes.create_empty(), STAFF_ID, 0, _content
	)

	assert_eq(outcome.code, ErrorCodes.RUNE_SLOT_EMPTY)


func test_a_rune_stays_in_the_staff_when_the_storage_is_full() -> void:
	var holdings := _holdings({"rune_pierce_1": 1})
	var plan := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 0)
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(STAFF_ID, "iron_staff_volley", 0, 0, 0)
	]
	var grid_size := _content.inventory_grid_config.storage_grid_size
	for row in grid_size.y:
		for column in grid_size.x:
			if column == 0 and row < 4:
				continue
			storage.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	var full := ItemHoldings.create([], storage)

	var outcome := RuneSocketing.plan_remove(full, plan.staff_runes, STAFF_ID, 0, _content)

	assert_eq(outcome.code, ErrorCodes.RUNE_NO_STORAGE_SPACE)


func _swap(
	holdings: ItemHoldings, staff_runes: StaffRunes, rune_item_id: String, slot_index: int
) -> Outcome:
	return RuneSocketing.plan_swap(
		holdings, staff_runes, NO_QUALITIES, STAFF_ID, rune_item_id, slot_index, _content
	)


func test_a_swap_puts_the_old_rune_back_and_the_new_one_in() -> void:
	# PRD GUI-Untermenüs P1: Im Runenwahl-Fenster tauscht ein Klick die Rune eines belegten Platzes
	# in einem Schritt, damit der Stab nie halb leer zurückbleibt.
	var holdings := _holdings({"rune_pierce_1": 1, "rune_burst_1": 1})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 0)

	var outcome := _swap(first.holdings, first.staff_runes, "rune_burst_1", 0)

	assert_true(outcome.is_ok, outcome.message)
	var plan := outcome as RuneSocketPlan
	assert_eq(plan.staff_runes.get_set(STAFF_ID).get_support(0).rune_id, &"burst")
	assert_eq(plan.holdings.count_of("rune_pierce_1"), 1)
	assert_eq(plan.holdings.count_of("rune_burst_1"), 0)


func test_a_swap_into_a_free_slot_is_an_insert() -> void:
	var outcome := _swap(
		_holdings({"rune_pierce_1": 1}), StaffRunes.create_empty(), "rune_pierce_1", 1
	)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq((outcome as RuneSocketPlan).staff_runes.get_set(STAFF_ID).get_support(1).level, 1)


func test_a_swap_to_a_higher_level_of_the_same_rune_is_allowed() -> void:
	var holdings := _holdings({"rune_pierce_1": 1, "rune_pierce_2": 1})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 0)

	var outcome := _swap(first.holdings, first.staff_runes, "rune_pierce_2", 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq((outcome as RuneSocketPlan).staff_runes.get_set(STAFF_ID).get_support(0).level, 2)


func test_a_refused_swap_leaves_everything_as_it_was() -> void:
	# Durchbohren steckt schon in Platz 1: in Platz 0 darf es nicht noch einmal hinein.
	var holdings := _holdings({"rune_pierce_1": 1, "rune_pierce_2": 1, "rune_burst_1": 1})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 1)
	var both := _inserted(first.holdings, first.staff_runes, "rune_burst_1", 0)

	var outcome := _swap(both.holdings, both.staff_runes, "rune_pierce_2", 0)

	assert_eq(outcome.code, ErrorCodes.RUNE_DUPLICATE_SUPPORT)
	assert_eq(both.staff_runes.get_set(STAFF_ID).get_support(0).rune_id, &"burst")


func test_a_staff_with_runes_cannot_be_destroyed_sold_or_salvaged() -> void:
	var holdings := (
		SaveFixture
		. holdings_with(
			{"rune_pierce_1": 1},
			_content,
			(
				ItemHoldings
				. create(
					[],
					[
						GridItemEntry.create(STAFF_ID, "iron_staff_volley", 0, 0, 0),
						GridItemEntry.create("staff-2", "novice_staff", 1, 0, 0),
					]
				)
			)
		)
	)
	var plan := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_1", 0)
	var no_upgrades: Dictionary[String, int] = {}
	var state := ItemUpgradeState.create(plan.holdings, no_upgrades)
	var save_data := SaveData.create_new(_content).with_holdings(plan.holdings)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(plan.staff_runes)
	)
	var ids: Array[String] = [STAFF_ID]

	assert_eq(
		ItemDestruction.plan_item_destruction(state, STAFF_ID, _content, plan.staff_runes).code,
		ErrorCodes.STAFF_HAS_RUNES
	)
	assert_eq(ItemSale.plan_sale(save_data, ids, _content).code, ErrorCodes.STAFF_HAS_RUNES)
	assert_eq(
		StaffRules.check_may_leave(plan.holdings, ids, _content, plan.staff_runes).code,
		ErrorCodes.STAFF_HAS_RUNES
	)
	assert_true(
		ItemDestruction.plan_item_destruction(state, "staff-2", _content, plan.staff_runes).is_ok,
		"der leere zweite Stab darf weg"
	)


func test_a_rune_stack_can_be_destroyed_but_not_the_last_skill_rune() -> void:
	var holdings := _holdings({"rune_pierce_1": 2, "skill_rune_fireball": 1})
	var no_upgrades: Dictionary[String, int] = {}
	var state := ItemUpgradeState.create(holdings, no_upgrades)
	var empty := StaffRunes.create_empty()
	var pierce_stack := ""
	var skill_stack := ""
	for grid_entry in holdings.get_all_entries():
		if grid_entry.item_id == "rune_pierce_1":
			pierce_stack = grid_entry.instance_id
		if grid_entry.item_id == "skill_rune_fireball":
			skill_stack = grid_entry.instance_id

	assert_true(ItemDestruction.plan_item_destruction(state, pierce_stack, _content, empty).is_ok)
	assert_eq(
		ItemDestruction.plan_item_destruction(state, skill_stack, _content, empty).code,
		ErrorCodes.RUNE_LAST_SKILL
	)
	var socketed := _inserted(holdings, empty, "skill_rune_fireball", RuneSocketing.SKILL_SLOT)
	var with_spare := SaveFixture.holdings_with(
		{"skill_rune_fireball": 1}, _content, socketed.holdings
	)
	var spare_stack := ""
	for grid_entry in with_spare.get_all_entries():
		if grid_entry.item_id == "skill_rune_fireball":
			spare_stack = grid_entry.instance_id
	assert_true(
		(
			ItemDestruction
			. plan_item_destruction(
				ItemUpgradeState.create(with_spare, no_upgrades),
				spare_stack,
				_content,
				socketed.staff_runes
			)
			. is_ok
		),
		"eine Fertigkeits-Rune steckt noch im Stab"
	)


func test_staff_runes_survive_the_document() -> void:
	var holdings := _holdings({"rune_pierce_2": 1, "skill_rune_fireball": 1})
	var first := _inserted(holdings, StaffRunes.create_empty(), "rune_pierce_2", 1)
	var both := _inserted(
		first.holdings, first.staff_runes, "skill_rune_fireball", RuneSocketing.SKILL_SLOT
	)

	var document := both.staff_runes.to_dict()
	# Aus der Datei kommen alle Zahlen als float zurück.
	var read := StaffRunes.from_dict(JSON.parse_string(JSON.stringify(document)))

	assert_eq(
		document,
		{
			STAFF_ID:
			{
				"skill": "fireball",
				"supports": [{"slot": 1, "rune": "pierce", "level": 2, "instance_id": ""}],
				"bound_skill": "",
				"trigger": {},
			}
		}
	)
	assert_eq(read.get_set(STAFF_ID).skill_rune_id, &"fireball")
	assert_eq(read.get_set(STAFF_ID).get_support(1).level, 2)


func test_a_broken_document_is_refused() -> void:
	assert_null(StaffRunes.from_dict([]))
	assert_null(StaffRunes.from_dict({"a": 1}))
	assert_null(StaffRunes.from_dict({"a": {"skill": 3, "supports": []}}))
	assert_null(
		StaffRunes.from_dict(
			{"a": {"skill": "", "supports": [{"slot": -1, "rune": "x", "level": 1}]}}
		)
	)
	assert_null(
		StaffRunes.from_dict(
			{"a": {"skill": "", "supports": [{"slot": 0, "rune": "x", "level": 0}]}}
		)
	)
	assert_not_null(StaffRunes.from_dict({}))
