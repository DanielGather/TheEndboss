extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.1 und 5.3, Etappe 9): Bindungsplatz nur in den vier
# Boss-Stäben (Annahme A3, Frage F2) und die fünf Auslöser-Runen als eigene Runen-Art
# (`TriggerRuneDef`, Items `TriggerRuneItemDef`). Was sie auslösen, kommt in Etappe 11.

const BOSS_STAFFS: Array[String] = [
	"warlock_staff", "deathknight_staff", "deathknight_rune_staff", "soul_shepherd_staff"
]
const TRIGGER_IDS: Array[StringName] = [
	&"trigger_crit", &"trigger_kill", &"trigger_blink", &"trigger_cadence", &"trigger_pain"
]

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func test_only_the_four_boss_staffs_have_bound_spell_slots() -> void:
	var with_slots: Array[String] = []
	for item in _content.items:
		if item is StaffItemDef and (item as StaffItemDef).has_bound_spell_slots:
			with_slots.append(item.id)
	with_slots.sort()
	var expected := BOSS_STAFFS.duplicate()
	expected.sort()

	assert_eq(with_slots, expected)


func test_the_catalog_has_the_five_trigger_runes_in_three_levels() -> void:
	var ids: Array[StringName] = []
	for trigger in _content.runes.trigger_runes:
		ids.append(trigger.id)

	assert_eq(ids, TRIGGER_IDS)
	for trigger_id in TRIGGER_IDS:
		for level in range(1, 4):
			var item := _content.get_item("rune_%s_%d" % [trigger_id, level]) as TriggerRuneItemDef
			assert_not_null(item, "%s Stufe %d" % [trigger_id, level])
			assert_eq(item.level, level)
			assert_eq(item.trigger_rune.id, trigger_id)
		assert_null(_content.get_item("rune_%s_4" % trigger_id), "keine Stufe 4")
	assert_eq(_content.runes.get_trigger_item_ids().size(), 15)


func test_the_lockouts_follow_the_prd() -> void:
	var crit := _content.runes.get_trigger_rune(&"trigger_crit")
	var cadence := _content.runes.get_trigger_rune(&"trigger_cadence")
	var blink := _content.runes.get_trigger_rune(&"trigger_blink")
	var pain := _content.runes.get_trigger_rune(&"trigger_pain")

	assert_eq(crit.lockout_ms_by_level, [1500, 1200, 1000] as Array[int])
	assert_eq(
		_content.runes.get_trigger_rune(&"trigger_kill").lockout_ms_by_level,
		crit.lockout_ms_by_level
	)
	assert_eq(pain.lockout_ms_by_level, [3000, 2500, 2000] as Array[int])
	assert_eq(cadence.count_by_level, [6, 5, 4] as Array[int])
	assert_eq(blink.count_by_level, [2, 3, 4] as Array[int])


func test_trigger_runes_have_distinct_accent_colors() -> void:
	var colors: Array[Color] = []
	for trigger in _content.runes.trigger_runes:
		assert_false(colors.has(trigger.accent_color), String(trigger.id))
		colors.append(trigger.accent_color)


func test_a_trigger_rune_without_a_value_per_level_is_invalid() -> void:
	var trigger := _content.runes.get_trigger_rune(&"trigger_crit").duplicate() as TriggerRuneDef
	trigger.lockout_ms_by_level = [1500] as Array[int]

	assert_false(trigger.validate(3).is_empty())


func test_the_level_text_names_lockout_and_count() -> void:
	var cadence := _content.runes.get_trigger_rune(&"trigger_cadence")
	var crit := _content.runes.get_trigger_rune(&"trigger_crit")

	assert_string_contains(cadence.describe_level(2), "5.")
	assert_string_contains(crit.describe_level(1), "1,5 s")


func test_the_rune_catalog_stays_valid() -> void:
	assert_eq(_content.runes.validate(), [] as Array[String])
