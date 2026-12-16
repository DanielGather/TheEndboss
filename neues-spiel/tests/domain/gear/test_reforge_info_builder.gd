extends GutTest

# Item-Umbau Teil 2, Etappe 7 (PRD Item-Umschmieden 8, Regel 12): die Seite „Schmiede“ in der
# Enzyklopädie. Erwartete Werte aus den Configs nachgerechnet:
# - `reforge_config.tres`: 2 Barren je Wurf (Kupfer für Krypta und Warlock, Eisen für Friedhof und
#   Deathknight), Gewicht des besseren Tiers 0,5 (1 : 0,5 → 67 % : 33 %), Sockel 1, 2, 4, 8
#   Geisteressenz, Qualität 3 Knochenstaub, Nachfrage ab Meisterwerk.
# - `ItemCorruptionConfig` (Standard): 1 Schwarzglut, Gewichte 25/20/15/30/10 (Summe 100), Fenster
#   des dritten Affixes 2 Tiers breit.
# - `essence_config.tres`: Klein T6, Mittel T6–T5 … Glorreich T2–T1; +1 Geschoss nur Überragend und
#   Glorreich.
# - Beste Tiers der Herkünfte (`GearSourceDef`): Krypta 4, Warlock 3, Friedhof 1, Deathknight 1.
# - Elite-Tabellen: Krypta Klein 1–5, Mittel ab 3, Groß ab 6; Friedhof Groß 1–5, Prächtig 3–9,
#   Überragend ab 6, Glorreich ab 10.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _texts() -> Array[String]:
	var texts: Array[String] = []
	for section in ReforgeInfoBuilder.build(content):
		for line in section.lines:
			texts.append(line.text)
	return texts


func _section(heading: String) -> InfoSection:
	for section in ReforgeInfoBuilder.build(content):
		if section.heading == heading:
			return section
	return null


func _find_line(text: String) -> InfoLine:
	for section in ReforgeInfoBuilder.build(content):
		for line in section.lines:
			if line.text == text:
				return line
	return null


func test_every_section_is_on_the_page_of_the_forge() -> void:
	var sections := ReforgeInfoBuilder.build(content)

	assert_eq(sections.size(), 9)
	for section in sections:
		assert_eq(section.category, InfoSection.Category.SMITHING, section.heading)
		assert_false(section.lines.is_empty(), section.heading)
	assert_eq(sections[0].heading, "Werkbank")
	assert_true(sections[0].has_heading_color)


func test_the_workbench_names_its_steps_in_their_order() -> void:
	assert_has(
		_texts(),
		(
			"Die Schritte: Neu würfeln, Sockel hinzufügen, Qualität neu würfeln, Nachglühen,"
			+ " Festhalten, Übertragen, Auswählen, Verderben. Keiner lässt sich rückgängig machen."
		)
	)
	assert_has(_texts(), "Stäbe und Rahmen lassen sich nicht umschmieden.")


func test_the_boss_steps_name_their_resource_and_what_they_do() -> void:
	var line := _find_line(
		(
			"Nachglühen (Höllenfunke): Würfelt für 1 Höllenfunken die Werte aller Plätze neu, auch den"
			+ " Grundwert. Affixe und Tiers bleiben; die neuen Werte können auch schlechter sein. Der"
			+ " Höllenfunke fällt beim Warlock."
		)
	)

	assert_not_null(line)
	if line != null:
		assert_eq(line.icon_ref, "material-hell-spark")
	assert_has(
		_texts(), "Verderbte Stücke, Unikate, Stäbe und Rahmen lassen sich damit nicht verändern."
	)
	for start: String in [
		"Festhalten (Frostsiegel): ",
		"Übertragen (Gebundene Seele): ",
		"Auswählen (Verbotene Seite): "
	]:
		var found := false
		for text in _texts():
			found = found or text.begins_with(start)
		assert_true(found, start)


# Item-Umbau Teil 3, Etappe 8 (PRD 4.2 und 7): Unter jedem Schritt steht, welcher Boss die Ressource
# wie oft gibt, aus den Material-Tabellen: Warlock, Deathknight und Seelenhirte ohne Bedingung mit
# 50 % 1 Stück, mit 1/2/3 Bedingungen sicher 1/2/3; der Archivar immer 2 je Sieg.
func test_each_boss_step_names_its_boss_and_the_amount_per_tier() -> void:
	var texts := _texts()
	var tiered := (
		" – ohne Bedingung: mit 50 % 1 Stück · mit 1 Bedingung: 1 Stück"
		+ " · mit 2 Bedingungen: 2 Stück · ab 3 Bedingungen: 3 Stück"
	)

	assert_has(texts, "Quelle: Warlock" + tiered)
	assert_has(texts, "Quelle: Deathknight" + tiered)
	assert_has(texts, "Quelle: Der Seelenhirte" + tiered)
	assert_has(texts, "Quelle: Der Archivar – 2 Stück je Sieg")
	var section := _section("Schritte mit Boss-Ressourcen")
	var afterglow_index := -1
	for line_index in section.lines.size():
		if section.lines[line_index].text.begins_with("Nachglühen (Höllenfunke)"):
			afterglow_index = line_index
	assert_eq(section.lines[afterglow_index + 1].text, "Quelle: Warlock" + tiered)
	assert_string_contains(" ".join(texts), "im Laden gibt es sie nicht")


func test_the_reroll_names_its_cost_per_origin_and_the_weights() -> void:
	var reroll := _section("Neu würfeln")

	assert_not_null(reroll)
	assert_eq(reroll.heading_color, Color(1, 0.6, 0.3))
	assert_has(
		_texts(),
		(
			"Kosten je Wurf: eine Essenz und 2 Barren, je nach Herkunft des Stücks (Kupferbarren:"
			+ " Krypta, Warlock · Eisenbarren: Friedhof, Deathknight)"
		)
	)
	assert_has(
		_texts(),
		(
			"Jeder Affix würfelt sein Tier im Fenster der Essenz für sich: bei zwei Tiers das"
			+ " schlechtere mit 67 %, das bessere mit 33 %."
		)
	)


func test_every_essence_has_its_window_and_where_it_drops() -> void:
	var texts := _texts()

	assert_has(texts, "Kleine Essenz: T6 · im Dungeon: Krypta auf Stufe 1–5")
	assert_has(texts, "Mittlere Essenz: T6 bis T5 · im Dungeon: Krypta ab Stufe 3")
	assert_has(
		texts, "Große Essenz: T5 bis T4 · im Dungeon: Krypta ab Stufe 6, Friedhof auf Stufe 1–5"
	)
	assert_has(texts, "Prächtige Essenz: T4 bis T3 · im Dungeon: Friedhof auf Stufe 3–9")
	assert_has(texts, "Überragende Essenz: T3 bis T2 · im Dungeon: Friedhof ab Stufe 6")
	assert_has(texts, "Glorreiche Essenz: T2 bis T1 · im Dungeon: Friedhof ab Stufe 10")
	var small := _find_line("Kleine Essenz: T6 · im Dungeon: Krypta auf Stufe 1–5")
	assert_false(small.icon_ref.is_empty(), "mit dem Symbol der Essenz")


func test_only_the_restricted_count_affix_names_its_essences() -> void:
	var texts := _texts()

	assert_has(texts, "+1 Geschoss nur mit diesen Essenzen: Überragende Essenz, Glorreiche Essenz")
	for text in texts:
		assert_false(text.begins_with("+1 Durchschlag nur"), text)


func test_the_origin_cap_per_origin_with_an_example() -> void:
	var texts := _texts()

	assert_not_null(_section("Herkunfts-Grenze"))
	assert_has(texts, "Höchstens: Krypta T4 · Warlock T3 · Friedhof T1 · Deathknight T1")
	assert_has(
		texts,
		"Beispiel: Glorreiche Essenz (T2 bis T1) auf einem Stück der Herkunft Krypta ergibt T4."
	)


func test_the_sockets_name_the_slots_the_limit_and_each_cost() -> void:
	var texts := _texts()

	assert_has(
		texts,
		(
			"Gibt einem Stück (Helm, Schulterplatten, Amulett, Ring) einen weiteren Sockel, bis"
			+ " höchstens 4. Geprägte Relikte bleiben, wo sie sind."
		)
	)
	assert_has(
		texts,
		(
			"Kosten: 1. Sockel 1 × Geisteressenz · 2. Sockel 2 × Geisteressenz · 3. Sockel 4 ×"
			+ " Geisteressenz · 4. Sockel 8 × Geisteressenz"
		)
	)


func test_the_quality_reroll_names_cost_confirmation_and_the_find_chances() -> void:
	var texts := _texts()

	assert_has(
		texts,
		(
			"Würfelt die Qualität mit den Chancen des Funds neu, für 3 × Knochenstaub. Sie kann auch"
			+ " schlechter werden; ab Meisterwerk fragt die Werkbank vorher nach."
		)
	)
	var masterwork := _find_line("Meisterwerk: 4 %")
	assert_not_null(masterwork)
	assert_true(masterwork.has_color, "in der Farbe der Stufe")
	assert_has(texts, "Normal: 60 %")
	assert_has(texts, "Kunstwerk: 1 %")


func test_corruption_lists_every_outcome_with_its_chance() -> void:
	var section := _section("Ausrüstung verderben")
	var corruption := content.reforge_config.corruption

	assert_not_null(section)
	assert_eq(section.heading_color, corruption.corrupted_text_color, "lesbares Karmesin")
	var texts := _texts()
	assert_has(
		texts,
		(
			"Dritter Affix – 25 %: Ein weiterer Affix aus dem Pool kommt dazu, aus dem besten Fenster"
			+ " der Herkunft."
		)
	)
	assert_has(texts, "Nichts – 30 %: Das Stück ist nur verderbt.")
	var decay := _find_line(
		"Zerfall – 10 %: Einer der Affixe verschwindet; das Stück hat danach einen Affix weniger."
	)
	assert_not_null(decay)
	assert_eq(decay.tone, InfoLine.Tone.WORSE)
	assert_true(_starts_any(texts, "Überladen – 20 %"))
	assert_true(_starts_any(texts, "Umbruch – 15 %"))


func test_corruption_names_its_cost_and_the_window_of_the_third_affix() -> void:
	var texts := _texts()

	assert_true(_starts_any(texts, "Verdirbt ein Stück für 1 × Schwarzglut"))
	assert_has(
		texts,
		(
			"Fenster des dritten Affixes: Krypta T5 bis T4 · Warlock T4 bis T3 · Friedhof T2 bis T1"
			+ " · Deathknight T2 bis T1"
		)
	)


func test_a_changed_config_changes_the_page() -> void:
	var changed := content.duplicate() as GameContent
	var reforge := content.reforge_config.duplicate(true) as ReforgeConfig
	reforge.reroll_ingot_count = 3
	reforge.quality_cost = 5
	reforge.corruption.decay_weight = 0
	changed.reforge_config = reforge

	var texts: Array[String] = []
	for section in ReforgeInfoBuilder.build(changed):
		for line in section.lines:
			texts.append(line.text)

	assert_true(_contains_any(texts, "und 3 Barren"))
	assert_true(_contains_any(texts, "5 × Knochenstaub"))
	assert_false(_starts_any(texts, "Zerfall –"))


func test_the_terms_have_a_tooltip() -> void:
	var terms := _section("Begriffe der Schmiede")

	assert_not_null(terms)
	# Seit Item-Umbau Teil 3, Etappe 8 mit Nachglühen, Festhalten, Übertragen und Auswählen.
	assert_eq(terms.lines.size(), 8)
	for line in terms.lines:
		assert_true(line.tooltip.contains("Betrifft:"), line.text)


func test_without_texts_there_is_no_page() -> void:
	var changed := content.duplicate() as GameContent
	changed.dungeon = content.dungeon.duplicate() as DungeonContent
	changed.dungeon.info_ui = content.dungeon.info_ui.duplicate() as DungeonInfoUiConfig
	changed.dungeon.info_ui.reforge_info = null

	assert_eq(ReforgeInfoBuilder.build(changed).size(), 0)


func test_the_forge_page_stands_in_the_rules_window_and_the_encyclopedia_chapter() -> void:
	var encyclopedia := load("res://src/config/encyclopedia/encyclopedia_config.tres")
	var chapter_pages: Array[int] = []
	for chapter: EncyclopediaChapterDef in encyclopedia.chapters:
		chapter_pages.append_array(chapter.categories)

	assert_has(chapter_pages, InfoSection.Category.SMITHING)
	assert_eq(DungeonInfoUiConfig.new().category_labels[InfoSection.Category.SMITHING], "Schmiede")
	assert_has(DungeonInfoData.RULES_CATEGORIES, InfoSection.Category.SMITHING)


func _starts_any(texts: Array[String], prefix: String) -> bool:
	for text in texts:
		if text.begins_with(prefix):
			return true
	return false


func _contains_any(texts: Array[String], part: String) -> bool:
	for text in texts:
		if text.contains(part):
			return true
	return false
