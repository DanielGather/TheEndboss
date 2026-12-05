extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.3, Etappe 11): Auslöser-Runen lassen sich verschmelzen
# wie Unterstützungs-Runen (3 gleiche einer Stufe werden 1 der nächsten, bis Stufe 3), bleiben in
# der Enzyklopädie verdeckt, bis man eine hatte (im Lager oder im Stab), und ihr Infokasten im Lager
# nennt jede Stufe.

const STAFF: String = "staff-sources"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _holdings(materials: Dictionary[String, int]) -> ItemHoldings:
	return SaveFixture.holdings_with(materials, _content)


func test_three_equal_trigger_runes_become_one_of_the_next_level() -> void:
	var config := _content.runes.config
	var holdings := _holdings({"rune_trigger_crit_1": 3, "ingot_copper": 1})

	var plan := RuneMerge.plan_merge(holdings, "rune_trigger_crit_1", _content) as RuneMergePlan

	assert_not_null(plan)
	assert_eq(plan.result_item_id, "rune_trigger_crit_2")
	assert_eq(plan.holdings_after.count_of("rune_trigger_crit_1"), 0)
	assert_eq(plan.holdings_after.count_of("rune_trigger_crit_2"), 1)
	assert_eq(plan.holdings_after.count_of(config.merge_cost_item_id), 0)
	assert_eq(plan.xp_reward, config.merge_xp_reward)


func test_a_trigger_rune_on_its_top_level_or_too_few_cannot_be_merged() -> void:
	var holdings := _holdings(
		{"rune_trigger_kill_3": 3, "rune_trigger_pain_1": 2, "ingot_copper": 5}
	)

	assert_eq(
		RuneMerge.plan_merge(holdings, "rune_trigger_kill_3", _content).code,
		ErrorCodes.RUNE_MERGE_TOP_LEVEL
	)
	assert_eq(
		RuneMerge.plan_merge(holdings, "rune_trigger_pain_1", _content).code,
		ErrorCodes.RUNE_MERGE_NOT_POSSIBLE
	)


func test_trigger_runes_stay_hidden_until_found_or_socketed() -> void:
	var fresh := SaveData.create_new(_content)
	var hidden := FoundItems.get_hidden_rune_names(fresh, _content)
	for rune in _content.runes.trigger_runes:
		assert_true(hidden.has(rune.display_name), rune.display_name)

	var entry := GridItemEntry.create("trigger-1", "rune_trigger_blink_2", 0, 0, 0)
	var found := FoundItems.record(
		fresh.with_storage_grid([entry] as Array[GridItemEntry]), _content
	)
	assert_false(FoundItems.get_hidden_rune_names(found, _content).has("Blink-Auslöser"))

	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var supports: Dictionary[int, SocketedRune] = {}
	var rune_set := StaffRuneSet.create(AbilityHit.SOURCE_FIREBALL, supports).with_trigger(
		&"trigger_pain", 1
	)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	var socketed := fresh.with_active_grid([staff] as Array[GridItemEntry]).with_meta_progression(
		fresh.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)
	assert_false(FoundItems.get_hidden_rune_names(socketed, _content).has("Schmerz-Auslöser"))


func test_the_tooltip_of_a_trigger_rune_names_every_level_and_marks_its_own() -> void:
	var ui := _content.runes.ui
	var item := _content.runes.get_trigger_item("rune_trigger_crit_2")

	var lines := RuneTexts.build_trigger_item_lines(item, _content, ui)

	assert_eq(lines[0], ui.trigger_kind_text)
	assert_eq(lines[1], item.trigger_rune.description)
	for level in range(1, 4):
		var line := ui.level_line_format.format(
			{"level": str(level), "text": item.trigger_rune.describe_level(level)}
		)
		var expected := ui.own_level_mark + line if level == 2 else line
		assert_true(lines.has(expected), expected)
	assert_eq(
		lines[-1], ui.item_hint_format.format({"count": str(_content.runes.config.runes_per_merge)})
	)
