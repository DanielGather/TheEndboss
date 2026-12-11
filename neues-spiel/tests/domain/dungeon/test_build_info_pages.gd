extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen, Etappe A8, Regel 12): Die Seiten „Zauber und Karten“
# und „Wegmarken“ erklären alles aus Phase A aus den echten Configs. Jede Wegmarken-Option, jede
# Entwicklung, Vollendung und Verschmelzung eines Start-Zaubers und jede Blitz-Form steht dort; die
# Zahlen kommen aus den Configs.

const CONTENT_PATH: String = "res://src/config/game_content.tres"
const ENCYCLOPEDIA_PATH: String = "res://src/config/encyclopedia/encyclopedia_config.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(CONTENT_PATH) as GameContent


func _all_text(sections: Array[InfoSection]) -> String:
	var parts: PackedStringArray = []
	for section in sections:
		parts.append(section.heading)
		for line in section.lines:
			parts.append(line.text)
	return "\n".join(parts)


func test_every_waypoint_option_stands_with_its_condition() -> void:
	var text := _all_text(WaypointInfoBuilder.build(_content))
	var config := _content.dungeon.waypoints

	for option in config.options:
		assert_string_contains(text, option.label)
		assert_string_contains(text, option.description)
		if option.unlock != null:
			var count := GermanNumberFormat.format_whole_number(option.unlock.count)
			assert_string_contains(text, option.unlock.describe(count))
	assert_string_contains(text, config.filler.label, "der Lückenfüller")


func test_the_waypoint_rules_name_every_level() -> void:
	var rules := WaypointInfoBuilder.build(_content)[0]
	var text := _all_text([rules] as Array[InfoSection])

	for stage in _content.dungeon.waypoints.stages:
		assert_string_contains(text, str(stage.level))


func test_every_section_of_the_pages_is_on_its_own_page() -> void:
	for section in WaypointInfoBuilder.build(_content):
		assert_eq(section.category, InfoSection.Category.WAYPOINTS)
	for section in SpellBuildInfoBuilder.build(_content):
		assert_eq(section.category, InfoSection.Category.SPELL_BUILDS)


func test_every_evolution_of_a_start_spell_stands_on_the_page() -> void:
	var text := _all_text(SpellBuildInfoBuilder.build(_content))
	var evolutions := 0

	for option in _content.dungeon.abilities.upgrades:
		if option.is_evolution():
			evolutions += 1
			assert_string_contains(text, option.label)
			assert_string_contains(text, option.description)
	assert_gt(evolutions, 0, "Phase A hat Entwicklungen")


func test_every_lightning_form_stands_on_the_page() -> void:
	var text := _all_text(SpellBuildInfoBuilder.build(_content))
	var variant := _content.dungeon.abilities.get_form_variant(Element.Kind.LIGHTNING)

	for form_text in variant.texts:
		if not form_text.label.is_empty():
			assert_string_contains(text, form_text.label)


func test_every_frost_form_stands_on_the_page() -> void:
	var text := _all_text(SpellBuildInfoBuilder.build(_content))
	var variant := _content.dungeon.abilities.get_form_variant(Element.Kind.FROST)

	assert_not_null(variant)
	for form_text in variant.texts:
		if not form_text.label.is_empty():
			assert_string_contains(text, form_text.label)


func test_the_choice_rules_name_every_reaction() -> void:
	var text := _all_text(SpellBuildInfoBuilder.build(_content))

	for option_id: String in ["plasma", "thermal_shock", "superconductor"]:
		assert_string_contains(text, _content.dungeon.abilities.get_upgrade(option_id).label)


func test_the_numbers_come_from_the_configs() -> void:
	var text := _all_text(SpellBuildInfoBuilder.build(_content))
	var pool := _content.dungeon.upgrade_pool
	var cap := _content.dungeon.dungeon_config.upgrade_limits.max_more_damage_factor

	assert_string_contains(text, "%d %%" % roundi(pool.resonance_per_match * 100.0))
	assert_string_contains(text, "höchstens das %d-Fache" % roundi(cap))
	assert_string_contains(text, "Zauberrang %d" % pool.evolution_spell_rank)
	assert_string_contains(text, "Zauberrang %d" % pool.completion_spell_rank)


func test_only_locked_options_are_hidden() -> void:
	var config := _content.dungeon.waypoints
	var hidden := WaypointInfoBuilder.get_hidden_names(_content, PackedStringArray())

	for option in config.options:
		assert_eq(hidden.has(option.label), option.unlock != null, option.label)


func test_an_unlocked_option_is_no_longer_hidden() -> void:
	var locked := _content.dungeon.waypoints.options.filter(
		func(option: WaypointOption) -> bool: return option.unlock != null
	)
	var first: WaypointOption = locked[0]

	var hidden := WaypointInfoBuilder.get_hidden_names(_content, PackedStringArray([first.id]))

	assert_false(hidden.has(first.label))
	assert_eq(hidden.size(), locked.size() - 1)


func test_both_pages_are_in_the_rules_window_and_the_encyclopedia() -> void:
	var encyclopedia := load(ENCYCLOPEDIA_PATH) as EncyclopediaConfig
	var chaptered: Array[int] = []
	for chapter in encyclopedia.chapters:
		chaptered.append_array(chapter.categories)

	for category: InfoSection.Category in [
		InfoSection.Category.SPELL_BUILDS, InfoSection.Category.WAYPOINTS
	]:
		assert_has(DungeonInfoData.RULES_CATEGORIES, category)
		assert_has(chaptered, category)
