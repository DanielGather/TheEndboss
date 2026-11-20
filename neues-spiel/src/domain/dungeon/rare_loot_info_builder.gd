class_name RareLootInfoBuilder
extends RefCounted
## Seltene Beute im Regeln-Fenster des Dungeons (Regel 12, PRD_Beute_Fortschrittskette 10), auf der
## Seite „Beute“: was als selten gilt (Schwelle aus der `LootFeedbackConfig`) und wie es sich zeigt.
## Nur in einem Dungeon mit eigenen Beute-Tabellen (die Drops der Gegner sind nie selten). Texte aus
## der `DungeonInfoUiConfig`.


static func build(
	game_content: GameContent, dungeon: DungeonDef, texts: DungeonInfoUiConfig
) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	if dungeon.loot == null:
		return sections
	var section := InfoSection.create(texts.rare_loot_heading, InfoSection.Category.DROPS)
	var percent := UpgradeStrengthTexts.format_number(
		game_content.loot_feedback.rare_threshold * 100.0
	)
	section.add(InfoLine.create(texts.rare_loot_rule_format.format({"percent": percent})))
	section.add(InfoLine.create(texts.rare_loot_feedback_text))
	sections.append(section)
	return sections
