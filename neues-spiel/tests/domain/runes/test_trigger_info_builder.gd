extends DungeonInfoTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 7, Etappe 12, Regel 12): Block B im Regeln-Fenster und in
# der Enzyklopädie. Die neue Seite „Zweitzauber und Auslöser“ erklärt Bindungsplatz (nur in den
# Boss-Stäben), Auslöser und Sperrzeit, was ein ausgelöster Zauber je Zauber tut (60 %, Strahl 1 s,
# Geist 6 s, höchstens 2), jede Auslöser-Rune mit ihren Stufen und ihrem Preis beim Händler und die
# drei auslösenden Unterstützungs-Runen. Zahlen aus den Configs (`bound_spell_config.tres`,
# `rune_catalog.tres`, `shop_config.tres`); die Texte stehen in der `TriggerInfoConfig`.

const SPELL_NAMES: Array[String] = [
	"Feuerball",
	"Kettenblitz",
	"Pulsschlag",
	"Frostlanze",
	"Glutstrahl",
	"Glutgeister",
	"Runenmine",
]

var _content: GameContent
var _sections: Array[InfoSection]


func before_all() -> void:
	_content = SaveFixture.load_content()
	_sections = TriggerInfoBuilder.build(_content)


func _find(heading: String) -> InfoSection:
	for section in _sections:
		if section.heading == heading:
			return section
	return null


func _lines(heading: String) -> Array[String]:
	var texts: Array[String] = []
	var section := _find(heading)
	if section == null:
		return texts
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_every_section_is_on_the_new_page() -> void:
	assert_gt(_sections.size(), 0)
	for section in _sections:
		assert_eq(section.category, InfoSection.Category.TRIGGERS, section.heading)
	assert_eq(
		_content.dungeon.info_ui.get_category_label(InfoSection.Category.TRIGGERS),
		"Zweitzauber und Auslöser"
	)


func test_the_rules_name_the_boss_staffs_and_the_share_of_damage() -> void:
	var texts := _content.runes.bound_spell.info
	var rules := " ".join(_lines(texts.rules_heading))

	assert_true(_find(texts.rules_heading).has_heading_color)
	assert_eq(_find(texts.rules_heading).heading_color, texts.accent_color)
	for item in _content.items:
		var staff := item as StaffItemDef
		if staff == null:
			continue
		assert_eq(
			rules.contains(staff.display_name), staff.has_bound_spell_slots, staff.display_name
		)
	assert_string_contains(rules, "60 %")
	assert_string_contains(rules, "Sperrzeit")


func test_every_spell_says_what_it_does_when_triggered() -> void:
	var texts := _content.runes.bound_spell.info
	var lines := _lines(texts.cast_heading)

	for spell_name in SPELL_NAMES:
		var found := lines.filter(func(line: String) -> bool: return line.begins_with(spell_name))
		assert_eq(found.size(), 1, spell_name)
	var joined := "\n".join(lines)
	assert_string_contains(joined, "Glutstrahl: ein Strahl für 1 s")
	assert_string_contains(joined, "6 s")
	assert_string_contains(joined, "höchstens 2")


func test_every_trigger_rune_has_its_section_with_levels() -> void:
	var catalog := _content.runes
	for rune in catalog.trigger_runes:
		var section := _find(rune.display_name)
		assert_not_null(section, rune.display_name)
		if section == null:
			continue
		assert_eq(section.heading_color, rune.accent_color, rune.display_name)
		var lines := _lines(rune.display_name)
		assert_true(lines.has(rune.description), rune.display_name)
		for level in range(1, catalog.config.max_level + 1):
			assert_true(
				lines.has("Stufe %d: %s" % [level, rune.describe_level(level)]),
				"%s Stufe %d: %s" % [rune.display_name, level, str(lines)]
			)
		# Seit dem Shop-Umbau (07.12.) fällt sie im Dungeon; einen Preis gibt es nicht mehr.
		assert_false(
			lines.any(func(line: String) -> bool: return line.contains("Händler")),
			rune.display_name
		)


func test_the_three_triggering_support_runes_are_explained() -> void:
	var texts := _content.runes.bound_spell.info
	var joined := " ".join(_lines(texts.support_heading))

	for rune_id: StringName in [&"reverb", &"death_spark", &"overcharge"]:
		assert_string_contains(joined, _content.runes.get_support_rune(rune_id).display_name)
	assert_string_contains(joined, "Diener")


func test_the_page_is_in_the_rules_window_and_in_the_runes_chapter() -> void:
	assert_true(DungeonInfoData.RULES_CATEGORIES.has(InfoSection.Category.TRIGGERS))
	assert_true(_build().get_categories().has(InfoSection.Category.TRIGGERS))
	var encyclopedia := (
		load("res://src/config/encyclopedia/encyclopedia_config.tres") as EncyclopediaConfig
	)
	var chapter_of_runes: EncyclopediaChapterDef = null
	for chapter in encyclopedia.chapters:
		if chapter.categories.has(InfoSection.Category.RUNES):
			chapter_of_runes = chapter
	assert_not_null(chapter_of_runes)
	assert_true(chapter_of_runes.categories.has(InfoSection.Category.TRIGGERS))


func test_the_terms_explain_bound_slot_trigger_and_lockout() -> void:
	var ui := load("res://src/config/dungeon/ability_list_ui_config.tres") as AbilityListUiConfig
	var terms: Array[String] = []
	for term in ui.terms:
		terms.append(term.term)

	for wanted: String in ["Bindungsplatz", "Auslöser", "Sperrzeit"]:
		assert_true(terms.has(wanted), wanted)


func test_the_texts_are_valid() -> void:
	assert_eq(_content.runes.bound_spell.info.validate(), [] as Array[String])
	var broken := TriggerInfoConfig.new()
	broken.rules_lines = ["{unbekannt}"] as Array[String]
	broken.cast_lines = [] as Array[String]
	assert_eq(broken.validate().size(), 2, str(broken.validate()))
