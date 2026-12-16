class_name BossTierInfoBuilder
extends RefCounted
## Die Erklärung einer Boss-Stufe für das "i" der Boss-Auswahl (PRD Balancing-Leiter 7, Regel 12):
## was auf dieser Stufe wächst (Leben, Schaden, Tempo, mit den Affixen eingerechnet), welche Affixe
## gelten, die Belohnung und die Zielstärke, dazu wie Boss-Stufen funktionieren. Dazu als eigene
## Seite die Beute dieser Stufe mit den Werten der Teile (`BossLootInfoBuilder`; Wunsch von Daniel
## vom 20.11.2026: was keine Kampfmechanik ist, steht hier und nicht in den Regeln im Kampf), beim
## Seelenhirten auch die Seite „Ausrüstung“ (`SoulShepherdInfoBuilder.add_equipment`). Alle
## Texte aus der `DungeonInfoUiConfig`, alle Zahlen aus den Configs. Reine Funktion (Regel 5).


## Der Inhalt für diesen Boss mit diesen Bedingungen (der Boss braucht `tiers`): Die Werte sind die
## des Kampfs, Belohnung und Beute die der Stufe, die der Zahl der Bedingungen entspricht. `profile`
## ist die Figur mit ihrer aktuellen Ausrüstung (für die Seite „Ausrüstung“ des Seelenhirten),
## `loot_pity` die Zähler des Pech-Ausgleichs (für die Unikate auf der Seite „Beute“).
static func build(
	encounter: BossEncounterConfig,
	conditions: BossConditionSet,
	content: GameContent,
	texts: DungeonInfoUiConfig,
	profile: PlayerCombatProfile,
	loot_pity: Dictionary[String, int] = {}
) -> DungeonInfoData:
	var category := InfoSection.Category.LADDER
	var tier := conditions.tier
	var tier_def := encounter.tiers.get_tier(tier)
	var modifiers := conditions.modifiers
	var data := DungeonInfoData.new()
	data.title = texts.boss_tier_title_format.format(
		{"boss": encounter.display_name, "tier": str(tier)}
	)

	var growth := InfoSection.create(texts.boss_tier_growth_heading, category)
	growth.add(
		InfoLine.create(_factor_line(texts.boss_tier_hp_format, modifiers.target_hp_multiplier))
	)
	growth.add(
		InfoLine.create(_factor_line(texts.boss_tier_damage_format, modifiers.damage_multiplier))
	)
	growth.add(
		InfoLine.create(_factor_line(texts.boss_tier_speed_format, modifiers.speed_multiplier))
	)
	var target := conditions.recommended_power
	growth.add(
		InfoLine.create(
			texts.boss_tier_target_format.format(
				{"target": GermanNumberFormat.format_whole_number(roundf(target))}
			)
		)
	)
	data.add_section(growth)

	var affixes := InfoSection.create(texts.ladder_affix_heading, category)
	if modifiers.affixes.is_empty():
		affixes.add(InfoLine.create(texts.ladder_no_affix_text))
	for affix in modifiers.affixes:
		var values := {
			"icon": affix.icon, "name": affix.display_name, "description": affix.description
		}
		affixes.add(InfoLine.create(texts.ladder_affix_format.format(values)))
	data.add_section(affixes)

	var reward := InfoSection.create(texts.boss_tier_reward_heading, category)
	reward.add(InfoLine.create(LadderInfoBuilder.describe_reward(tier_def, content, texts)))
	data.add_section(reward)

	var rules := InfoSection.create(texts.ladder_boss_heading, category)
	rules.add(InfoLine.create(texts.ladder_boss_text))
	rules.add(InfoLine.create(texts.boss_tier_curve_text))
	data.add_section(rules)
	BossLootInfoBuilder.add_sections(data, encounter, tier, content, loot_pity)
	if encounter.soul_shepherd_gameplay != null:
		SoulShepherdInfoBuilder.add_equipment(
			data, encounter.soul_shepherd_gameplay.scaling, profile, encounter.soul_shepherd_texts
		)
	return data


## Eine Zeile mit einem Faktor, zwei Nachkommastellen und Komma (z. B. "×1,85").
static func _factor_line(template: String, factor: float) -> String:
	return template.format({"factor": ("%.2f" % factor).replace(".", ",")})
