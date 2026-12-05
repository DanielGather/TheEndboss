extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.1, Etappe 9): Bindungsplatz und Auslöser-Platz. Ein
# Boss-Stab (`StaffItemDef.has_bound_spell_slots`) trägt zusätzlich eine zweite Fertigkeits-Rune
# (`RuneSocketing.BOUND_SLOT`) und eine Auslöser-Rune (`RuneSocketing.TRIGGER_SLOT`). Je Fehlercode
# ein Test, dazu Herausnehmen, Dokument, Aufräumen beim Laden und die Zählung der Fertigkeits-Runen.

const BOSS_STAFF: String = "staff-boss"
const IRON_STAFF: String = "staff-iron"
const NO_QUALITIES: Dictionary[String, int] = {}
const FIREBALL: String = "skill_rune_fireball"
const CHAIN: String = "skill_rune_chain_lightning"
const CRIT_TRIGGER: String = "rune_trigger_crit_1"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _holdings(runes: Dictionary[String, int]) -> ItemHoldings:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(BOSS_STAFF, "warlock_staff", 0, 0, 0),
		GridItemEntry.create(IRON_STAFF, "iron_staff_volley", 3, 0, 0),
	]
	return SaveFixture.holdings_with(runes, _content, ItemHoldings.create([], storage))


func _insert(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	rune_item_id: String,
	slot_index: int,
	staff_id: String = BOSS_STAFF
) -> Outcome:
	return RuneSocketing.plan_insert(
		holdings, staff_runes, NO_QUALITIES, staff_id, rune_item_id, slot_index, _content
	)


func _inserted(
	holdings: ItemHoldings, staff_runes: StaffRunes, rune_item_id: String, slot_index: int
) -> RuneSocketPlan:
	var outcome := _insert(holdings, staff_runes, rune_item_id, slot_index)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as RuneSocketPlan


## Boss-Stab mit Feuerball als Hauptzauber, Kettenblitz gebunden, Krit-Auslöser.
func _full_boss_staff() -> RuneSocketPlan:
	var holdings := _holdings({FIREBALL: 1, CHAIN: 1, CRIT_TRIGGER: 1})
	var with_main := _inserted(
		holdings, StaffRunes.create_empty(), FIREBALL, RuneSocketing.SKILL_SLOT
	)
	var with_bound := _inserted(
		with_main.holdings, with_main.staff_runes, CHAIN, RuneSocketing.BOUND_SLOT
	)
	return _inserted(
		with_bound.holdings, with_bound.staff_runes, CRIT_TRIGGER, RuneSocketing.TRIGGER_SLOT
	)


func test_a_boss_staff_takes_a_bound_spell_and_a_trigger() -> void:
	var plan := _full_boss_staff()

	var rune_set := plan.staff_runes.get_set(BOSS_STAFF)
	assert_eq(rune_set.skill_rune_id, &"fireball")
	assert_eq(rune_set.bound_skill_rune_id, &"chain_lightning")
	assert_eq(rune_set.trigger_rune_id, &"trigger_crit")
	assert_eq(rune_set.trigger_level, 1)
	assert_eq(plan.holdings.count_of(CHAIN), 0)
	assert_eq(plan.holdings.count_of(CRIT_TRIGGER), 0)


func test_a_staff_without_bound_slots_refuses_both_new_slots() -> void:
	var holdings := _holdings({CHAIN: 1, CRIT_TRIGGER: 1})
	var empty := StaffRunes.create_empty()

	assert_eq(
		_insert(holdings, empty, CHAIN, RuneSocketing.BOUND_SLOT, IRON_STAFF).code,
		ErrorCodes.RUNE_NO_BOUND_SLOT
	)
	assert_eq(
		_insert(holdings, empty, CRIT_TRIGGER, RuneSocketing.TRIGGER_SLOT, IRON_STAFF).code,
		ErrorCodes.RUNE_NO_BOUND_SLOT
	)


func test_the_same_spell_never_sits_in_both_skill_slots() -> void:
	var holdings := _holdings({FIREBALL: 2, CHAIN: 1})
	var with_main := _inserted(
		holdings, StaffRunes.create_empty(), FIREBALL, RuneSocketing.SKILL_SLOT
	)

	assert_eq(
		_insert(with_main.holdings, with_main.staff_runes, FIREBALL, RuneSocketing.BOUND_SLOT).code,
		ErrorCodes.RUNE_BOUND_SAME_SPELL
	)

	var only_bound := _inserted(
		holdings, StaffRunes.create_empty(), CHAIN, RuneSocketing.BOUND_SLOT
	)
	var main_after := _insert(
		_holdings({CHAIN: 1}), only_bound.staff_runes, CHAIN, RuneSocketing.SKILL_SLOT
	)
	assert_eq(main_after.code, ErrorCodes.RUNE_BOUND_SAME_SPELL, "auch umgekehrt")


func test_swapping_the_main_spell_to_the_bound_one_is_refused_and_changes_nothing() -> void:
	var plan := _full_boss_staff()
	var holdings := SaveFixture.holdings_with({CHAIN: 1}, _content, plan.holdings)

	var swap := RuneSocketing.plan_swap(
		holdings,
		plan.staff_runes,
		NO_QUALITIES,
		BOSS_STAFF,
		CHAIN,
		RuneSocketing.SKILL_SLOT,
		_content
	)

	assert_eq(swap.code, ErrorCodes.RUNE_BOUND_SAME_SPELL)
	assert_eq(plan.staff_runes.get_set(BOSS_STAFF).skill_rune_id, &"fireball")


func test_a_trigger_rune_fits_only_the_trigger_slot() -> void:
	var holdings := _holdings({CRIT_TRIGGER: 1, CHAIN: 1, "rune_pierce_1": 1})
	var empty := StaffRunes.create_empty()

	for slot_index: int in [RuneSocketing.SKILL_SLOT, RuneSocketing.BOUND_SLOT, 0]:
		assert_eq(
			_insert(holdings, empty, CRIT_TRIGGER, slot_index).code,
			ErrorCodes.RUNE_WRONG_TRIGGER_SLOT,
			"Platz %d" % slot_index
		)
	assert_eq(
		_insert(holdings, empty, CHAIN, RuneSocketing.TRIGGER_SLOT).code,
		ErrorCodes.RUNE_WRONG_TRIGGER_SLOT
	)
	assert_eq(
		_insert(holdings, empty, "rune_pierce_1", RuneSocketing.TRIGGER_SLOT).code,
		ErrorCodes.RUNE_WRONG_TRIGGER_SLOT
	)


func test_a_support_rune_does_not_fit_the_bound_slot() -> void:
	var holdings := _holdings({"rune_pierce_1": 1})

	assert_eq(
		(
			_insert(holdings, StaffRunes.create_empty(), "rune_pierce_1", RuneSocketing.BOUND_SLOT)
			. code
		),
		ErrorCodes.RUNE_WRONG_KIND
	)


func test_occupied_bound_and_trigger_slots_are_refused() -> void:
	var plan := _full_boss_staff()
	var holdings := SaveFixture.holdings_with(
		{"skill_rune_pulse": 1, "rune_trigger_kill_1": 1}, _content, plan.holdings
	)

	assert_eq(
		_insert(holdings, plan.staff_runes, "skill_rune_pulse", RuneSocketing.BOUND_SLOT).code,
		ErrorCodes.RUNE_SLOT_OCCUPIED
	)
	assert_eq(
		_insert(holdings, plan.staff_runes, "rune_trigger_kill_1", RuneSocketing.TRIGGER_SLOT).code,
		ErrorCodes.RUNE_SLOT_OCCUPIED
	)


func test_bound_spell_and_trigger_come_back_when_taken_out() -> void:
	var plan := _full_boss_staff()

	var without_bound := (
		RuneSocketing.plan_remove(
			plan.holdings, plan.staff_runes, BOSS_STAFF, RuneSocketing.BOUND_SLOT, _content
		)
		as RuneSocketPlan
	)
	var without_trigger := (
		RuneSocketing.plan_remove(
			without_bound.holdings,
			without_bound.staff_runes,
			BOSS_STAFF,
			RuneSocketing.TRIGGER_SLOT,
			_content
		)
		as RuneSocketPlan
	)

	assert_eq(without_trigger.holdings.count_of(CHAIN), 1)
	assert_eq(without_trigger.holdings.count_of(CRIT_TRIGGER), 1)
	var rune_set := without_trigger.staff_runes.get_set(BOSS_STAFF)
	assert_eq(rune_set.bound_skill_rune_id, &"")
	assert_eq(rune_set.trigger_rune_id, &"")
	assert_eq(rune_set.skill_rune_id, &"fireball", "der Hauptzauber bleibt")
	assert_eq(
		(
			RuneSocketing
			. plan_remove(
				without_trigger.holdings,
				without_trigger.staff_runes,
				BOSS_STAFF,
				RuneSocketing.TRIGGER_SLOT,
				_content
			)
			. code
		),
		ErrorCodes.RUNE_SLOT_EMPTY
	)


func test_changing_main_or_support_runes_keeps_bound_spell_and_trigger() -> void:
	var plan := _full_boss_staff()
	var holdings := SaveFixture.holdings_with({"rune_pierce_1": 1}, _content, plan.holdings)

	var with_support := _inserted(holdings, plan.staff_runes, "rune_pierce_1", 0)
	var without_main := (
		RuneSocketing.plan_remove(
			with_support.holdings,
			with_support.staff_runes,
			BOSS_STAFF,
			RuneSocketing.SKILL_SLOT,
			_content
		)
		as RuneSocketPlan
	)
	var without_support := without_main.staff_runes.get_set(BOSS_STAFF).without_support(0)

	var kept_sets: Array[StaffRuneSet] = [
		with_support.staff_runes.get_set(BOSS_STAFF), without_support
	]
	for rune_set in kept_sets:
		assert_eq(rune_set.bound_skill_rune_id, &"chain_lightning")
		assert_eq(rune_set.trigger_rune_id, &"trigger_crit")


func test_a_corrupted_rune_fits_neither_new_slot() -> void:
	var save_data := SaveFixture.with_corrupted_piece(
		SaveData.create_new(_content).with_holdings(_holdings({})), &"pierce", 1, _content
	)
	var store := save_data.meta_progression.corrupted_runes
	var piece_id: String = store.runes.keys()[0]

	var codes: Array[String] = []
	for slot_index: int in [RuneSocketing.BOUND_SLOT, RuneSocketing.TRIGGER_SLOT]:
		codes.append(
			(
				RuneSocketing
				. plan_insert_corrupted(
					save_data.holdings,
					StaffRunes.create_empty(),
					store,
					NO_QUALITIES,
					BOSS_STAFF,
					piece_id,
					slot_index,
					_content
				)
				. code
			)
		)

	assert_eq(
		codes, [ErrorCodes.RUNE_WRONG_KIND, ErrorCodes.RUNE_WRONG_TRIGGER_SLOT] as Array[String]
	)


func test_the_document_keeps_bound_spell_and_trigger() -> void:
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"pulse").with_trigger(
		&"trigger_pain", 2
	)

	var document := StaffRunes.create({"s": rune_set} as Dictionary[String, StaffRuneSet]).to_dict()
	var restored := StaffRunes.from_dict(JSON.parse_string(JSON.stringify(document)))

	assert_eq(document["s"]["bound_skill"], "pulse")
	assert_eq(document["s"]["trigger"], {"rune": "trigger_pain", "level": 2})
	assert_eq(restored.get_set("s").bound_skill_rune_id, &"pulse")
	assert_eq(restored.get_set("s").trigger_rune_id, &"trigger_pain")
	assert_eq(restored.get_set("s").trigger_level, 2)
	var empty_document := StaffRuneSet.create(&"fireball").to_dict()
	assert_eq(empty_document["bound_skill"], "")
	assert_eq(empty_document["trigger"], {})


func test_a_document_without_the_new_fields_or_with_a_broken_trigger_is_refused() -> void:
	var old_set := {"skill": "fireball", "supports": []}
	var broken := {"skill": "fireball", "supports": [], "bound_skill": "", "trigger": {"rune": 3}}

	assert_null(StaffRuneSet.from_dict(old_set))
	assert_null(StaffRuneSet.from_dict(broken))


func test_a_staff_with_only_a_bound_spell_or_trigger_still_has_runes() -> void:
	var only_bound := StaffRuneSet.create().with_bound_skill(&"pulse")
	var only_trigger := StaffRuneSet.create().with_trigger(&"trigger_kill", 1)
	var staff_runes := StaffRunes.create(
		{"a": only_bound, "b": only_trigger} as Dictionary[String, StaffRuneSet]
	)

	assert_true(staff_runes.has_runes("a"))
	assert_true(staff_runes.has_runes("b"))
	assert_eq(staff_runes.count_skill_runes(), 1, "die gebundene Fertigkeits-Rune zählt mit")


func test_the_staff_may_not_leave_while_a_bound_spell_sits_in_it() -> void:
	var plan := _full_boss_staff()
	var only_bound := plan.staff_runes.with_set(
		BOSS_STAFF, StaffRuneSet.create().with_bound_skill(&"chain_lightning")
	)

	var outcome := StaffRules.check_may_leave(
		plan.holdings, [BOSS_STAFF] as Array[String], _content, only_bound
	)

	assert_eq(outcome.code, ErrorCodes.STAFF_HAS_RUNES)


func test_loading_returns_bound_spell_and_trigger_of_a_staff_without_bound_slots() -> void:
	var holdings := _holdings({})
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"pulse").with_trigger(
		&"trigger_kill", 2
	)
	var save_data := SaveData.create_new(_content).with_holdings(holdings)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({IRON_STAFF: rune_set} as Dictionary[String, StaffRuneSet])
		)
	)

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	var kept := cleaned.meta_progression.staff_runes.get_set(IRON_STAFF)
	assert_eq(kept.skill_rune_id, &"fireball")
	assert_eq(kept.bound_skill_rune_id, &"")
	assert_eq(kept.trigger_rune_id, &"")
	assert_eq(cleaned.holdings.count_of("skill_rune_pulse"), 1)
	assert_eq(cleaned.holdings.count_of("rune_trigger_kill_2"), 1)


func test_loading_keeps_bound_spell_and_trigger_in_a_boss_staff() -> void:
	var plan := _full_boss_staff()
	var save_data := SaveData.create_new(_content).with_holdings(plan.holdings)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(plan.staff_runes)
	)

	var cleaned := StaffRuneCleanup.clean(save_data, _content)

	assert_same(cleaned, save_data)


func test_a_bound_skill_rune_counts_as_owned_for_the_grant_and_as_found() -> void:
	var rune_set := StaffRuneSet.create(&"fireball").with_bound_skill(&"frost_lance")
	var save_data := SaveData.create_new(_content)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({BOSS_STAFF: rune_set} as Dictionary[String, StaffRuneSet])
		)
	)

	assert_false(
		FoundItems.get_hidden_rune_names(save_data, _content).has("Frostlanze"),
		"eine gebundene Rune ist gefunden"
	)
	var records := save_data.boss_records.duplicate()
	records["soul_shepherd"] = BossRecord.create(1, 1, 60000, 1, "0.1.8", 1)
	var reached := save_data.with_boss_records(records)
	var owed_ids: Array[StringName] = []
	for owed in SkillRuneGrant.find_owed(reached, _content):
		owed_ids.append(owed.id)
	assert_true(
		SkillRuneGrant.is_source_reached(_content.runes.get_skill_rune(&"frost_lance"), reached)
	)
	assert_false(owed_ids.has(&"frost_lance"), "die gebundene Rune wird nicht nachgereicht")


func test_a_trigger_rune_stack_may_be_thrown_away() -> void:
	var holdings := _holdings({CRIT_TRIGGER: 2})
	var stack_id := ""
	for entry in holdings.get_all_entries():
		if entry.item_id == CRIT_TRIGGER:
			stack_id = entry.instance_id

	var outcome := ItemDestruction.plan_item_destruction(
		ItemUpgradeState.create(holdings, {} as Dictionary[String, int]), stack_id, _content
	)

	assert_true(outcome.is_ok, outcome.message)
