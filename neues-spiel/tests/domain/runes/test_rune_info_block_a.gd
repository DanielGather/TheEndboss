extends DungeonInfoTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 7, Etappe 8, Regel 12): Block A im Regeln-Fenster und in
# der Enzyklopädie. Die vier neuen Zauber stehen mit Dungeon, Boss-Kampf, Tags und passenden Runen
# auf der Seite „Stäbe und Runen“ (Zahlen aus den Configs), jede mit mindestens acht passenden
# Unterstützungs-Runen (Akzeptanz 2). „Woher Runen kommen“ baut die Waren des Händlers aus der
# ShopConfig: Rudel, Opferglut und Kettenzündung liegen nur dort (nicht im Beute-Pool der
# RuneDropConfig), die Runenmine von Anfang an für 600 Gold, die übrigen Fertigkeits-Runen nach
# ihrer Quelle für 300 Gold. Die Tabelle „Was wirkt mit welchem Zauber“ nennt alle sieben Zauber und
# sagt dasselbe wie SpellFit. Die Seite des Passivbaums erklärt Begleiter-Knoten (Gefolge,
# Herdenführer). In der Enzyklopädie steckt kein verdeckter Name mitten in einem Wort.

const NEW_SPELLS: Array[String] = ["Frostlanze", "Glutstrahl", "Glutgeister", "Runenmine"]

var _content: GameContent
var _sections: Array[InfoSection]


func before_all() -> void:
	_content = SaveFixture.load_content()
	_sections = RuneInfoBuilder.build(_content)


func _find(heading: String) -> InfoSection:
	for section in _sections:
		if section.heading == heading:
			return section
	return null


func _text(heading: String) -> String:
	var lines: PackedStringArray = []
	for line in _find(heading).lines:
		lines.append(line.text)
	return "\n".join(lines)


func _offer_price(item_id: String) -> int:
	for offer in _content.shop_config.offers:
		if offer.item_id == item_id:
			return offer.price
	return -1


func _skill_tags(display_name: String) -> int:
	var tags_by_ability := _content.dungeon.abilities.get_ability_tags()
	for skill_rune in _content.runes.skill_runes:
		if skill_rune.display_name == display_name:
			return tags_by_ability.get(skill_rune.ability_id, 0)
	return 0


func _keystone_effects(display_name: String) -> Array[AbilityUpgradeEffect]:
	for keystone in _content.passive_tree.keystones:
		if keystone.display_name == display_name:
			return keystone.bonus.effects
	return [] as Array[AbilityUpgradeEffect]


# Glutstrahl und Glutgeister: die acht Runen für jede Fertigkeit plus Bündelung/Streulicht bzw.
# Rudel/Opferglut; die Frostlanze nimmt wie der Feuerball alle Projektil-Runen. Seit Etappe 11
# passen Widerhall, Todesfunke und Überladung zu jedem Zauber (+3).
func test_every_spell_has_its_section_with_at_least_eight_fitting_runes() -> void:
	var expected := {"Frostlanze": 20, "Glutstrahl": 13, "Glutgeister": 13, "Runenmine": 18}
	for skill_rune in _content.runes.skill_runes:
		var section := _find(skill_rune.display_name)
		assert_not_null(section, skill_rune.display_name)
		assert_eq(section.heading_color, skill_rune.accent_color, skill_rune.display_name)
		var fitting := 0
		for rune in _content.runes.support_runes:
			fitting += 1 if RuneTexts.fits_skill(rune, skill_rune, _content) else 0
		assert_gte(fitting, 8, skill_rune.display_name)
		if expected.has(skill_rune.display_name):
			assert_eq(fitting, expected[skill_rune.display_name], skill_rune.display_name)
			assert_string_contains(
				_text(skill_rune.display_name), "Passende Unterstützungs-Runen (%d): " % fitting
			)


func test_the_new_spells_explain_dungeon_and_boss_fight_with_numbers_from_the_configs() -> void:
	var abilities := _content.dungeon.abilities
	var lance := _text("Frostlanze")
	assert_string_contains(lance, "durchschlägt %d Gegner" % abilities.frost_lance.pierce_count)
	assert_string_contains(
		lance, "Umkreis von %d" % roundi(abilities.frost_lance.shatter_radius_px)
	)
	assert_string_contains(lance, "Tags: Projektil, Frost")
	var beam := _text("Glutstrahl")
	assert_string_contains(beam, "alle %d ms" % roundi(abilities.ember_beam.base_cooldown_ms))
	assert_string_contains(beam, "(Länge %d)" % roundi(abilities.ember_beam.arena_range_px))
	assert_string_contains(beam, "Tags: Feuer, Kanal")
	var spirits := _text("Glutgeister")
	assert_string_contains(spirits, "%d Geister" % abilities.ember_spirits.spirit_count)
	assert_string_contains(
		spirits, "Umkreis von %d" % roundi(abilities.ember_spirits.arena_range_px)
	)
	assert_string_contains(spirits, "Tags: Feuer, Begleiter")
	var mine := _text("Runenmine")
	assert_string_contains(mine, "höchstens %d zugleich" % abilities.rune_mine.max_mines)
	assert_string_contains(mine, "Tags: Fläche, Feuer, Falle")
	for spell_name in NEW_SPELLS:
		assert_false(_text(spell_name).contains("{"), "kein offener Platzhalter: " + spell_name)


func test_the_sources_name_every_skill_rune_and_what_only_the_merchant_sells() -> void:
	var sources := _text("Woher Runen kommen")

	assert_string_contains(
		sources,
		(
			"Der Händler verkauft diese Unterstützungs-Runen auf Stufe 1: Durchbohren, Schnelle "
			+ "Geschosse, Schwere Glut, Frostwechsel, Blitzwechsel, Verzweigung, Ausdehnung, "
			+ "Blutmagie, Rudel, Opferglut, Kettenzündung."
		)
	)
	assert_string_contains(
		sources,
		"Nur beim Händler, nie aus Truhen oder von Bossen: Rudel, Opferglut, Kettenzündung."
	)
	var mine_price := _offer_price("skill_rune_rune_mine")
	assert_eq(mine_price, 600)
	assert_string_contains(
		sources, "Runenmine: von Anfang an beim Händler für %d Gold." % mine_price
	)
	var lance_price := _offer_price("skill_rune_frost_lance")
	assert_string_contains(
		sources,
		(
			(
				"Frostlanze: sicher beim ersten Sieg im Boss-Kampf „Der Seelenhirte“. Wer ihn schon "
				+ "besiegt hat, findet sie in einer Tasche oder im Lager. Danach liegt sie beim Händler "
				+ "für %d Gold."
			)
			% lance_price
		)
	)
	assert_string_contains(
		sources, "Glutstrahl: sicher beim ersten Sieg im Boss-Kampf „Der Archivar“."
	)
	assert_string_contains(
		sources, "Glutgeister: sicher beim ersten Abschluss von Friedhof auf Stufe 5."
	)
	assert_false(sources.contains("{"), "kein offener Platzhalter")


func test_what_works_with_which_spell_names_every_spell() -> void:
	var fit := _text("Was wirkt mit welchem Zauber")

	for skill_rune in _content.runes.skill_runes:
		assert_string_contains(fit, skill_rune.display_name)
	assert_string_contains(fit, "Herdenführer")
	assert_string_contains(fit, "Zauberecho und Instabil")


# Die Sätze der Tabelle und SpellFit (dieselbe Prüfung wie im Runen-Fenster und im Passivbaum)
# dürfen sich nicht widersprechen.
func test_the_table_agrees_with_spell_fit() -> void:
	var fit := _text("Was wirkt mit welchem Zauber")
	var lance := _skill_tags("Frostlanze")
	var beam := _skill_tags("Glutstrahl")
	var spirits := _skill_tags("Glutgeister")
	var mine := _skill_tags("Runenmine")

	var sharpshooter := _keystone_effects("Scharfschütze")
	assert_eq(SpellFit.judge(sharpshooter, lance), SpellFit.Kind.BONUS_ONLY)
	assert_eq(SpellFit.judge(sharpshooter, mine), SpellFit.Kind.PRICE_ONLY)
	assert_eq(SpellFit.judge(sharpshooter, beam), SpellFit.Kind.NONE)
	assert_eq(SpellFit.judge(sharpshooter, spirits), SpellFit.Kind.NONE)
	var ash_sea := _keystone_effects("Aschenmeer")
	assert_eq(SpellFit.judge(ash_sea, lance), SpellFit.Kind.PRICE_ONLY)
	assert_eq(SpellFit.judge(ash_sea, mine), SpellFit.Kind.BONUS_ONLY)
	assert_eq(SpellFit.judge(ash_sea, beam), SpellFit.Kind.NONE)
	assert_string_contains(
		fit,
		(
			"Scharfschütze: Der Bonus gilt nur Geschossen (Feuerball, Frostlanze), der Preis trifft "
			+ "Flächen (Pulsschlag, Runenmine)."
		)
	)
	assert_string_contains(fit, "Steckt Kettenblitz, Glutstrahl oder Glutgeister im Stab")
	var tailwind := _keystone_effects("Windglut")
	assert_eq(SpellFit.judge(tailwind, lance), SpellFit.Kind.ALL)
	assert_eq(SpellFit.judge(tailwind, mine), SpellFit.Kind.NONE)
	assert_string_contains(fit, "Windglut nur mit Feuerball und Frostlanze.")
	var focused := StaffLoadout.build_trait_effects(
		_content.get_item("warlock_staff") as StaffItemDef
	)
	assert_eq(SpellFit.judge(focused, lance), SpellFit.Kind.ALL)
	assert_eq(SpellFit.judge(focused, beam), SpellFit.Kind.NONE)
	assert_string_contains(fit, "also nur mit Feuerball und Frostlanze.")


func test_the_page_of_the_passive_tree_explains_companion_nodes() -> void:
	var sections := PassiveTreeInfoBuilder.build(_content.passive_tree, "{value} {stat}")
	var term_line: InfoLine = null
	for section in sections:
		for line in section.lines:
			if line.text.begins_with("Begleiter-Knoten: "):
				term_line = line

	assert_not_null(term_line)
	if term_line == null:
		return
	assert_string_contains(term_line.text, "Gefolge")
	assert_string_contains(term_line.text, "Herdenführer")
	assert_false(term_line.tooltip.is_empty())


# Die Enzyklopädie ersetzt verdeckte Namen ohne Wortgrenzen; ein Name mitten in einem Wort
# („Glutgeistern“, „Seelenrufers“) hinterließe Reste wie „???n“.
func test_no_hidden_name_sits_inside_a_word_of_the_masked_pages() -> void:
	var fresh := SaveData.create_new(_content)
	var hidden := FoundItems.get_hidden_names(fresh, _content)
	hidden.append_array(VocationInfoBuilder.get_hidden_names(_content, false))
	var pages: Array[InfoSection.Category] = [
		InfoSection.Category.RUNES,
		InfoSection.Category.TERMS,
		InfoSection.Category.VOCATIONS,
		InfoSection.Category.PASSIVE_TREE,
		# Etappe 12: die Seite „Zweitzauber und Auslöser“.
		InfoSection.Category.TRIGGERS,
	]
	var page_data := DungeonInfoData.new()
	for section in _build().get_sections(pages):
		page_data.add_section(section)

	var masked := InfoMask.apply(page_data, hidden, "???", hidden)

	var glued := RegEx.create_from_string("\\?\\?\\?[A-Za-zÄÖÜäöüß]|[A-Za-zÄÖÜäöüß]\\?\\?\\?")
	for section in masked.sections:
		for line in section.lines:
			for text: String in [line.text, line.tooltip]:
				assert_null(glued.search(text), "%s: %s" % [section.heading, text])
	var headings: Array[String] = []
	for section in masked.sections:
		headings.append(section.heading)
	assert_false(headings.has("Glutstrahl"), "ungefunden: Abschnitt zu")
	assert_true(headings.has("Runenmine"), "beim Händler offen, nie verdeckt")
