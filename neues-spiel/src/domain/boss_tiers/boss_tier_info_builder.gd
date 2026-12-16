class_name BossTierInfoBuilder
extends RefCounted
## Die Erklärung eines Boss-Kampfs mit Bedingungen (PRD Boss-Bedingungen, Regel 12): für das
## Detailfenster der Boss-Auswahl, was die zugeschalteten Bedingungen ändern, für die Enzyklopädie
## alle Bedingungen des Bosses. Dazu je die Belohnung und wie Bedingungen funktionieren, als eigene
## Seite die Beute mit den Werten der Teile (`BossLootInfoBuilder`; Wunsch von Daniel vom
## 20.11.2026: was keine Kampfmechanik ist, steht hier und nicht in den Regeln im Kampf) und beim
## Seelenhirten die Seite „Ausrüstung“ (`SoulShepherdInfoBuilder.add_equipment`). Alle Texte aus
## der `DungeonInfoUiConfig`, alle Zahlen aus den Configs. Reine Funktion (Regel 5).

const CATEGORY := InfoSection.Category.BOSS_CONDITIONS


## Der Inhalt für diesen Boss mit diesen Bedingungen (der Boss braucht `tiers`): Die Werte sind die
## des Kampfs, Belohnung und Beute die der Zahl der Bedingungen. `profile` ist die Figur mit ihrer
## aktuellen Ausrüstung (für die Seite „Ausrüstung“ des Seelenhirten), `loot_pity` die Zähler des
## Pech-Ausgleichs (für die Unikate auf der Seite „Beute“).
static func build(
	encounter: BossEncounterConfig,
	conditions: BossConditionSet,
	content: GameContent,
	texts: DungeonInfoUiConfig,
	profile: PlayerCombatProfile,
	loot_pity: Dictionary[String, int] = {}
) -> DungeonInfoData:
	var modifiers := conditions.modifiers
	var data := DungeonInfoData.new()
	data.title = (
		texts
		. boss_tier_title_format
		. format(
			{
				"boss": encounter.display_name,
				"conditions": texts.boss_conditions.describe_count(conditions.conditions.size()),
			}
		)
	)

	var growth := InfoSection.create(texts.boss_tier_growth_heading, CATEGORY)
	growth.add(
		InfoLine.create(_factor_line(texts.boss_tier_hp_format, modifiers.target_hp_multiplier))
	)
	growth.add(
		InfoLine.create(_factor_line(texts.boss_tier_damage_format, modifiers.damage_multiplier))
	)
	growth.add(
		InfoLine.create(_factor_line(texts.boss_tier_speed_format, modifiers.speed_multiplier))
	)
	growth.add(
		InfoLine.create(_target_line(texts.boss_tier_target_format, conditions.recommended_power))
	)
	data.add_section(growth)

	var active := _build_conditions(conditions.conditions, texts)
	if active.lines.is_empty():
		active.add(InfoLine.create(texts.ladder_no_condition_text))
	data.add_section(active)

	var reward_heading := texts.boss_tier_reward_heading
	data.add_section(_build_reward(reward_heading, encounter, conditions.tier, content, texts))
	data.add_section(_build_rules(encounter, texts))
	_add_loot_and_equipment(data, encounter, conditions.tier, content, profile, loot_pity)
	return data


## Der Inhalt für die Enzyklopädie: die Grundform und alle Bedingungen des Bosses; Belohnung und
## Beute für so viele Bedingungen, wie `tier` entspricht. Parameter sonst wie bei `build`.
static func build_overview(
	encounter: BossEncounterConfig,
	tier: int,
	content: GameContent,
	texts: DungeonInfoUiConfig,
	profile: PlayerCombatProfile,
	loot_pity: Dictionary[String, int] = {}
) -> DungeonInfoData:
	var all_conditions := BossConditionSet.create(
		encounter.tiers.condition_ids, encounter.tiers, content.boss_affixes
	)
	var data := DungeonInfoData.new()
	data.title = encounter.display_name
	var base := InfoSection.create(texts.ladder_boss_base_heading, CATEGORY)
	var base_power := encounter.tiers.base_recommended_power
	base.add(InfoLine.create(_target_line(texts.ladder_boss_base_format, base_power)))
	data.add_section(base)
	data.add_section(_build_conditions(all_conditions.conditions, texts))
	var tier_count := encounter.tiers.get_tier_count()
	var reward_heading := texts.boss_tier_reward_heading_format.format(
		{"conditions": texts.boss_conditions.describe_tier(tier, tier_count)}
	)
	data.add_section(_build_reward(reward_heading, encounter, tier, content, texts))
	data.add_section(_build_rules(encounter, texts))
	_add_loot_and_equipment(data, encounter, tier, content, profile, loot_pity)
	return data


## Je Bedingung eine Zeile mit Beute-Bonus und Wirkung.
static func _build_conditions(
	conditions: Array[BossAffixDef], texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(texts.ladder_condition_heading, CATEGORY)
	for condition in conditions:
		var values := {
			"icon": condition.icon,
			"name": condition.display_name,
			"percent": UpgradeStrengthTexts.format_number(condition.loot_bonus_percent),
			"description": condition.description,
		}
		section.add(InfoLine.create(texts.ladder_condition_format.format(values)))
	return section


static func _build_reward(
	heading: String,
	encounter: BossEncounterConfig,
	tier: int,
	content: GameContent,
	texts: DungeonInfoUiConfig
) -> InfoSection:
	var section := InfoSection.create(heading, CATEGORY)
	var tier_def := encounter.tiers.get_tier(tier)
	section.add(InfoLine.create(LadderInfoBuilder.describe_reward(tier_def, content, texts)))
	return section


static func _build_rules(encounter: BossEncounterConfig, texts: DungeonInfoUiConfig) -> InfoSection:
	var section := InfoSection.create(texts.ladder_boss_heading, CATEGORY)
	section.add(InfoLine.create(texts.ladder_boss_text))
	var most := texts.boss_conditions.describe_from_tier(encounter.tiers.get_tier_count())
	section.add(
		InfoLine.create(
			texts.ladder_boss_count_format.format(
				{"most": most.left(1).to_upper() + most.substr(1)}
			)
		)
	)
	return section


static func _add_loot_and_equipment(
	data: DungeonInfoData,
	encounter: BossEncounterConfig,
	tier: int,
	content: GameContent,
	profile: PlayerCombatProfile,
	loot_pity: Dictionary[String, int]
) -> void:
	BossLootInfoBuilder.add_sections(data, encounter, tier, content, loot_pity)
	if encounter.soul_shepherd_gameplay != null:
		SoulShepherdInfoBuilder.add_equipment(
			data, encounter.soul_shepherd_gameplay.scaling, profile, encounter.soul_shepherd_texts
		)


static func _target_line(template: String, power: float) -> String:
	return template.format({"target": GermanNumberFormat.format_whole_number(roundf(power))})


## Eine Zeile mit einem Faktor, zwei Nachkommastellen und Komma (z. B. "×1,85").
static func _factor_line(template: String, factor: float) -> String:
	return template.format({"factor": ("%.2f" % factor).replace(".", ",")})
