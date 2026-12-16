class_name CorruptionInfoBuilder
extends RefCounted
## Die Seite „Schwarzglut und Verderben“ im Regeln-Fenster und in der Enzyklopädie (PRD
## Barriere/Schwarzglut/Verderben 7, Regel 12): Quellen der Schwarzglut, Zerlegen, Verderben mit den
## fünf Ausgängen und ihren Chancen, je Zusatzbonus ein Abschnitt unter seinem Namen (damit die
## Enzyklopädie ungefundene schließen kann), Runenstufen über 3 mit Rechenbeispiel und die
## Gold-Kugeln; dazu der Abschnitt „Barriere“ für die Seiten der Begriffe und der Charakterwerte.
## Texte aus der `CorruptionInfoConfig` (`RuneCorruptionConfig.info`), Zahlen aus den Configs.
## Reine Funktion (Regel 5).

const PERCENT: float = 100.0
const SECONDS_PER_MS: float = 0.001


## Die Seite und der Abschnitt „Barriere“ (Seite der Begriffe); leer ohne Texte.
static func build(game_content: GameContent) -> Array[InfoSection]:
	var sections: Array[InfoSection] = []
	var texts := _get_texts(game_content)
	if texts == null:
		return sections
	var catalog := game_content.runes
	var corruption := catalog.corruption
	sections.append(_build_black_ember(game_content, texts))
	sections.append(_build_dismantle(catalog.black_ember, texts))
	sections.append(_build_corruption(corruption, catalog.config, texts))
	sections.append(_build_bonus_rules(corruption, texts))
	for bonus in corruption.bonuses:
		sections.append(_build_bonus(bonus, game_content.element_config, texts))
	sections.append(_build_levels(game_content, texts))
	sections.append(_build_gold_orbs(corruption.gold_orb, texts))
	var barrier := build_barrier(game_content, InfoSection.Category.TERMS)
	if barrier != null:
		sections.append(barrier)
	return sections


## Der Abschnitt „Barriere“ auf dieser Seite (Begriffe im Regeln-Fenster, Charakterwerte in der
## Enzyklopädie); `null` ohne Texte.
static func build_barrier(game_content: GameContent, category: InfoSection.Category) -> InfoSection:
	var texts := _get_texts(game_content)
	if texts == null or texts.barrier == null:
		return null
	var barrier := texts.barrier
	var section := InfoSection.create(texts.barrier_heading, category)
	section.with_heading_color(barrier.accent_color)
	var values := {
		"delay": _number(barrier.recharge_delay_ms * SECONDS_PER_MS),
		"percent": _number(barrier.recharge_per_s_percent),
		"full": _number(PERCENT / barrier.recharge_per_s_percent),
		"per_cell": _number(_find_barrier_per_cell(game_content.frame_types)),
	}
	for line in texts.barrier_lines:
		section.add(InfoLine.create(line.format(values)))
	return section


## Die Texte der Seite, oder `null`, wenn der Inhalt kein Verderben kennt.
static func _get_texts(game_content: GameContent) -> CorruptionInfoConfig:
	var catalog := game_content.runes
	if catalog == null or catalog.corruption == null or catalog.black_ember == null:
		return null
	return catalog.corruption.info


static func _build_black_ember(
	game_content: GameContent, texts: CorruptionInfoConfig
) -> InfoSection:
	var ember := game_content.runes.black_ember
	var section := _create(texts.black_ember_heading, texts)
	var item := game_content.get_item(ember.item_id)
	var description := item.description if item != null else ""
	section.add(
		InfoLine.create(
			texts.black_ember_intro_format.format({"description": description}).strip_edges()
		)
	)
	var boss_conditions := game_content.dungeon.info_ui.boss_conditions
	var boss_values := {
		"conditions": boss_conditions.describe_from_tier(ember.boss_min_tier),
		"quantity": str(ember.boss_quantity),
		"higher_conditions": boss_conditions.describe_from_tier(ember.boss_higher_from_tier),
		"higher_quantity": str(ember.boss_higher_quantity),
		"untiered": str(ember.untiered_boss_quantity),
	}
	section.add(InfoLine.create(texts.boss_source_format.format(boss_values)))
	var dungeon_values := {
		"elite": _number(ember.elite_chance * PERCENT),
		"goblin": _number(ember.goblin_chance * PERCENT),
	}
	section.add(InfoLine.create(texts.dungeon_source_format.format(dungeon_values)))
	return section


static func _build_dismantle(ember: BlackEmberConfig, texts: CorruptionInfoConfig) -> InfoSection:
	var section := _create(texts.dismantle_heading, texts)
	var values := {
		"min_level": str(ember.dismantle_min_level), "quantity": str(ember.dismantle_quantity)
	}
	section.add(InfoLine.create(texts.dismantle_format.format(values)))
	return section


## Die Regeln und je Ausgang eine Zeile mit seiner Chance aus den Gewichten.
static func _build_corruption(
	corruption: RuneCorruptionConfig, rune_config: RuneConfig, texts: CorruptionInfoConfig
) -> InfoSection:
	var section := _create(texts.corruption_heading, texts)
	for rule_line in texts.corruption_rule_lines:
		section.add(InfoLine.create(rule_line.format({"cost": str(corruption.black_ember_cost)})))
	var weights: Array[int] = [
		corruption.bonus_weight,
		corruption.overload_weight,
		corruption.transform_weight,
		corruption.nothing_weight,
		corruption.shatter_weight,
	]
	var total := 0
	for weight in weights:
		total += maxi(weight, 0)
	var levels := {
		"max_level": str(rune_config.max_level), "max_item_level": str(rune_config.max_item_level)
	}
	for result: int in RuneCorruption.Result.values():
		if weights[result] <= 0 or total <= 0:
			continue
		var values := {
			"name": texts.outcome_names[result],
			"percent": _number(PERCENT * weights[result] / total),
			"text": texts.outcome_texts[result].format(levels),
		}
		var tone := (
			InfoLine.Tone.WORSE if result == RuneCorruption.Result.SHATTER else InfoLine.Tone.NORMAL
		)
		section.add(InfoLine.create(texts.outcome_format.format(values), tone))
	return section


## Wie die Boni gewürfelt werden: Anteil der Gruppen und die Chance eines bestimmten Bonus je
## Verderben (Ausgang × Gruppe ÷ Zahl der Boni der Gruppe).
static func _build_bonus_rules(
	corruption: RuneCorruptionConfig, texts: CorruptionInfoConfig
) -> InfoSection:
	var section := _create(texts.bonuses_heading, texts)
	var counts: Dictionary[bool, int] = {false: 0, true: 0}
	for bonus in corruption.bonuses:
		counts[bonus.is_double_edged] += 1
	var outcome_total := (
		corruption.bonus_weight
		+ corruption.overload_weight
		+ corruption.transform_weight
		+ corruption.nothing_weight
		+ corruption.shatter_weight
	)
	var group_total := corruption.common_bonus_weight + corruption.double_edged_bonus_weight
	var bonus_share := 0.0
	if outcome_total > 0 and group_total > 0.0:
		bonus_share = float(corruption.bonus_weight) / outcome_total / group_total
	var values := {
		"common": _number(PERCENT * corruption.common_bonus_weight / maxf(group_total, 1.0)),
		"double": _number(PERCENT * corruption.double_edged_bonus_weight / maxf(group_total, 1.0)),
		"common_count": str(counts[false]),
		"double_count": str(counts[true]),
		"common_each":
		_number(PERCENT * bonus_share * corruption.common_bonus_weight / maxi(counts[false], 1)),
		"double_each":
		_number(
			PERCENT * bonus_share * corruption.double_edged_bonus_weight / maxi(counts[true], 1)
		),
	}
	section.add(InfoLine.create(texts.bonuses_rule_format.format(values)))
	section.add(InfoLine.create(texts.bonuses_scope_text))
	return section


## Ein Bonus unter seinem Namen in seiner Akzentfarbe: Gruppe und Wirkung mit Zahlen, beim
## Würfeln eines Elements die Elemente.
static func _build_bonus(
	bonus: CorruptionBonusDef, elements: ElementConfig, texts: CorruptionInfoConfig
) -> InfoSection:
	var section := InfoSection.create(bonus.display_name, InfoSection.Category.CORRUPTION)
	section.with_heading_color(bonus.accent_color)
	var kind := texts.double_edged_kind_text if bonus.is_double_edged else texts.common_kind_text
	section.add(
		InfoLine.create(texts.bonus_line_format.format({"kind": kind, "text": bonus.describe()}))
	)
	if bonus.rolled_elements.is_empty() or elements == null:
		return section
	var names := PackedStringArray()
	for kind_of_element in bonus.rolled_elements:
		var element_def := elements.get_element(kind_of_element)
		if element_def != null:
			names.append(element_def.display_name)
	section.add(
		InfoLine.create(
			texts.bonus_elements_format.format({"elements": texts.name_separator.join(names)})
		)
	)
	return section


## Die Regeln der Runenstufen über 3 und das Rechenbeispiel (überladene Rune, Leitrune davor, Stab
## mit Lehrmeister), mit derselben Herleitung wie im Runen-Fenster.
static func _build_levels(game_content: GameContent, texts: CorruptionInfoConfig) -> InfoSection:
	var rune_config := game_content.runes.config
	var levels := {
		"max_level": str(rune_config.max_level),
		"max_item_level": str(rune_config.max_item_level),
		"max_effective_level": str(rune_config.max_effective_level),
	}
	var section := _create(texts.levels_heading_format.format(levels), texts)
	for level_line in texts.levels_lines:
		section.add(InfoLine.create(level_line.format(levels)))
	var example := _describe_example(game_content)
	if not example.is_empty():
		section.add(InfoLine.create(texts.levels_example_format.format({"derivation": example})))
	return section


## „Stufe 4 + 1 Lehrmeister + 1 Leitrune = Stufe 6“; leer ohne Stab mit Lehrmeister oder Leitrune.
static func _describe_example(game_content: GameContent) -> String:
	var catalog := game_content.runes
	var guide_bonuses: Array[RuneLevelBonus] = []
	for bonus in catalog.corruption.bonuses:
		if bonus.get_neighbor_level_bonus() != 0:
			guide_bonuses.append(
				RuneLevelBonus.create(
					RuneLevelBonus.Source.GUIDE_RUNE,
					bonus.get_neighbor_level_bonus(),
					bonus.display_name
				)
			)
			break
	if guide_bonuses.is_empty() or catalog.ui == null:
		return ""
	for item in game_content.items:
		var staff := item as StaffItemDef
		if staff == null or not staff.staff_trait is StaffTraitRuneLevelBonus:
			continue
		var derivation := StaffLoadout.derive_level(
			staff, catalog.config.max_item_level, catalog.config, guide_bonuses
		)
		return RuneTexts.describe_level_derivation(derivation, catalog.ui)
	return ""


static func _build_gold_orbs(
	gold_orb: GoldOrbLootConfig, texts: CorruptionInfoConfig
) -> InfoSection:
	var section := _create(texts.gold_orb_heading, texts)
	if gold_orb == null:
		return section
	var values := {
		"gold": str(gold_orb.gold_per_orb), "per_tier": str(gold_orb.gold_per_orb_per_tier)
	}
	section.add(InfoLine.create(texts.gold_orb_format.format(values)))
	return section


## Barriere je belegtem Feld des Rahmen-Typs, der Barriere gibt (0 ohne einen).
static func _find_barrier_per_cell(frame_types: FrameTypeConfig) -> float:
	if frame_types == null:
		return 0.0
	for type_def in frame_types.types:
		if type_def != null and type_def.is_flat() and type_def.stats.has(Stats.StatKey.BARRIER):
			return type_def.flat_bonus_per_cell
	return 0.0


## Ein Abschnitt der Seite, die Überschrift in der Akzentfarbe der Seite.
static func _create(heading: String, texts: CorruptionInfoConfig) -> InfoSection:
	return InfoSection.create(heading, InfoSection.Category.CORRUPTION).with_heading_color(
		texts.accent_color
	)


static func _number(number: float) -> String:
	return RuneTexts.format_number(number)
