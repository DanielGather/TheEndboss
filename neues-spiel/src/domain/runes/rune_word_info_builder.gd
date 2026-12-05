class_name RuneWordInfoBuilder
extends RefCounted
## Die Seite „Runenwörter“ im Regeln-Fenster und in der Enzyklopädie (PRD Zauber, Auslöser,
## Runenwörter 6 und 7, Etappe 15, Regel 12): die Regeln, wie man ein Wort entdeckt (mit der
## Runentafel und ihren Quellen) und je Wort ein Abschnitt. Ein bekanntes Wort (`known_word_ids`)
## steht unter seinem Namen in seiner Akzentfarbe (lesbar aufgehellt, Regel 14) mit Beschreibung,
## Runenfolge, nötigen Tags und jeder Stufe; ein unbekanntes nur als „???“ mit der Zahl seiner
## Runen (F4). Texte aus der `RuneWordInfoConfig` (`RuneWordCatalog.info`), Zahlen aus den
## Configs. Reine Funktion (Regel 5).


## Die Abschnitte der Seite; leer ohne Wörter oder Texte.
static func build(
	game_content: GameContent, known_word_ids: PackedStringArray
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var catalog := game_content.runes
	if catalog == null or catalog.words == null or catalog.words.info == null:
		return sections
	var words := catalog.words
	var texts := words.info
	sections.append(_build_rules(words, texts))
	sections.append(_build_discovery(game_content, words, texts))
	for word in words.words:
		if known_word_ids.has(String(word.id)):
			sections.append(_build_known(word, game_content, texts))
		else:
			sections.append(_build_unknown(word, texts))
	return sections


## Die Namen, die das Verdecken der Enzyklopädie (`InfoMask`) lesbar lassen soll: die Runentafel
## (sie ist eine Regel, kein Fund) und von jedem bekannten Wort sein Name und die Namen seiner Runen
## (die Tafel oder das Bilden hat sie schon verraten).
static func get_kept_names(
	game_content: GameContent, known_word_ids: PackedStringArray
) -> Array[String]:
	var names: Array[String] = []
	var catalog := game_content.runes
	if catalog == null or catalog.words == null:
		return names
	if catalog.words.tablet != null:
		var tablet_name := game_content.get_display_name(catalog.words.tablet.item_id)
		if not tablet_name.is_empty():
			names.append(tablet_name)
	for word in catalog.words.words:
		if not known_word_ids.has(String(word.id)):
			continue
		names.append(word.display_name)
		for rune_name in _rune_names(word, catalog):
			if not names.has(rune_name):
				names.append(rune_name)
	return names


## „Sperrfeuer – Mehrfachprojektile → Schnellfeuer“: die Runenfolge mit dem Trenner der Tafel.
static func describe_sequence(word: RuneWordDef, catalog: RuneCatalog) -> String:
	var separator := " → "
	if catalog.words != null and catalog.words.tablet != null:
		separator = catalog.words.tablet.rune_separator
	return separator.join(PackedStringArray(_rune_names(word, catalog)))


static func _build_rules(words: RuneWordCatalog, texts: RuneWordInfoConfig) -> InfoSection:
	var section := _create(texts.rules_heading, texts.accent_color)
	var values := {
		"max_level": str(words.max_word_level),
		"level_count": str(words.level_count),
	}
	for line in texts.rules_lines:
		section.add(InfoLine.create(line.format(values)))
	return section


static func _build_discovery(
	game_content: GameContent, words: RuneWordCatalog, texts: RuneWordInfoConfig
) -> InfoSection:
	var section := _create(texts.discovery_heading, texts.accent_color)
	var tablet := words.tablet
	var boss_names := PackedStringArray()
	var tablet_name := ""
	var percent := "0"
	if tablet != null:
		tablet_name = game_content.get_display_name(tablet.item_id)
		percent = RuneTexts.format_number(tablet.gold_chest_chance * RuneTexts.PERCENT)
		for boss_id in tablet.first_victory_boss_ids:
			var encounter := game_content.get_boss_encounter(boss_id)
			if encounter != null:
				boss_names.append(encounter.display_name)
	var values := {
		"tablet": tablet_name,
		"percent": percent,
		"bosses": texts.boss_separator.join(boss_names),
	}
	for line in texts.discovery_lines:
		section.add(InfoLine.create(line.format(values)))
	return section


## Ein bekanntes Wort: Beschreibung, Runenfolge, nötige Tags und jede Stufe.
static func _build_known(
	word: RuneWordDef, game_content: GameContent, texts: RuneWordInfoConfig
) -> InfoSection:
	var catalog := game_content.runes
	var section := InfoSection.create(word.display_name, InfoSection.Category.RUNE_WORDS)
	var heading_color := word.accent_color
	if catalog.ui != null:
		heading_color = ColorContrast.readable(
			word.accent_color, catalog.ui.text_background_color, catalog.ui.min_text_contrast
		)
	section.with_heading_color(heading_color)
	section.add(InfoLine.create(word.description))
	section.add(
		InfoLine.create(texts.sequence_format.format({"runes": describe_sequence(word, catalog)}))
	)
	if word.required_tags != 0 and catalog.ui != null:
		section.add(
			InfoLine.create(
				texts.tags_format.format({"tags": catalog.ui.describe_tags(word.required_tags)})
			)
		)
	var strength_texts := UpgradeStrengthTexts.new()
	for level in range(1, catalog.words.level_count + 1):
		var line_format := (
			texts.level_format
			if level <= catalog.words.max_word_level
			else texts.bonus_level_format
		)
		(
			section
			. add(
				(
					InfoLine
					. create(
						(
							line_format
							. format(
								{
									"level": str(level),
									"text":
									word.get_effect(level).describe_strength(strength_texts),
								}
							)
						)
					)
				)
			)
		)
	return section


## Ein unbekanntes Wort: nur „???“ und die Zahl seiner Runen.
static func _build_unknown(word: RuneWordDef, texts: RuneWordInfoConfig) -> InfoSection:
	var section := _create(texts.unknown_heading, texts.accent_color)
	section.add(
		InfoLine.create(texts.unknown_line_format.format({"count": str(word.rune_ids.size())}))
	)
	return section


static func _rune_names(word: RuneWordDef, catalog: RuneCatalog) -> Array[String]:
	var names: Array[String] = []
	for rune_id in word.rune_ids:
		var rune := catalog.get_support_rune(rune_id)
		names.append(rune.display_name if rune != null else String(rune_id))
	return names


static func _create(heading: String, color: Color) -> InfoSection:
	return InfoSection.create(heading, InfoSection.Category.RUNE_WORDS).with_heading_color(color)
