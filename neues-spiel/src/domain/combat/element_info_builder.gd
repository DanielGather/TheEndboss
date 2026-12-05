class_name ElementInfoBuilder
extends RefCounted
## Elemente und Zustände im Regeln-Fenster und in der Enzyklopädie (PRD Elemente und Zustände 9,
## Regel 12): die Seite „Elemente und Zustände“ mit den Zahlen aus der `StatusEffectConfig`,
## Schwäche und Resistenz auf der Karte eines Gegners, der Elite-Faktor und der Zuschlag je
## Dungeon-Stufe. Texte aus der `ElementInfoConfig` (`ElementConfig.info`). Reine Funktion
## (Regel 5).

const SECONDS_PER_MS: float = 0.001
const PERCENT: float = 100.0


## Die Seite „Elemente und Zustände“; leer, wenn der Inhalt keine Elemente oder Zustände hat.
static func build(game_content: GameContent) -> Array[InfoSection]:
	var elements := game_content.element_config
	var status := game_content.dungeon.status_effects
	if elements == null or elements.info == null or status == null:
		return [] as Array[InfoSection]
	var texts := elements.info
	var dungeon := game_content.dungeon
	return (
		[
			_build_elements(elements),
			_build_resistances(texts, dungeon.scaling, dungeon.elite.multipliers),
			_build_burn(texts, status, elements),
			_build_chill(texts, status, elements),
			_build_shock(texts, status, elements),
			_build_bosses(texts, status),
		]
		as Array[InfoSection]
	)


## Die Zeilen zu Schwäche und Resistenz auf der Karte eines Gegners, mit den Werten dieser Stufe
## (`resistances` nach `EnemyResistanceScaling`, `null` = alles 0). Leer ohne Texte.
static func describe_enemy(
	resistances: ElementResistances, elements: ElementConfig
) -> Array[InfoLine]:
	var lines: Array[InfoLine] = []
	if elements == null or elements.info == null:
		return lines
	var texts := elements.info
	for kind: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		var percent := 0.0 if resistances == null else resistances.get_percent(kind)
		var element_def := elements.get_element(kind)
		if is_zero_approx(percent) or element_def == null:
			continue
		var template := texts.enemy_resistance_format
		var tone := InfoLine.Tone.WORSE
		if percent < 0.0:
			template = texts.enemy_weakness_format
			tone = InfoLine.Tone.BETTER
		var values := {"element": element_def.display_name, "percent": _number(absf(percent))}
		lines.append(
			InfoLine.create(template.format(values), tone).with_swatch(element_def.accent_color)
		)
	if lines.is_empty():
		lines.append(InfoLine.create(texts.enemy_neutral_text))
	return lines


## Die Zeile zum Elite-Faktor der Resistenzen (leer ohne Texte).
static func describe_elite(
	multipliers: EliteMultipliers, scaling: EnemyScalingConfig, elements: ElementConfig
) -> String:
	if elements == null or elements.info == null:
		return ""
	return (
		elements
		. info
		. elite_resistance_format
		. format(
			{
				"factor": _number(multipliers.resistance_factor),
				"cap": _number(scaling.resistance_cap_percent),
			}
		)
	)


## Die Zeile zum Zuschlag je Dungeon-Stufe (leer ohne Texte).
static func describe_tiers(scaling: EnemyScalingConfig, elements: ElementConfig) -> String:
	if elements == null or elements.info == null or scaling == null:
		return ""
	return (
		elements
		. info
		. ladder_resistance_format
		. format(
			{
				"start_tier": str(scaling.resistance_start_tier),
				"per_tier": _number(scaling.resistance_per_tier_percent),
				"cap": _number(scaling.resistance_cap_percent),
			}
		)
	)


static func _build_elements(elements: ElementConfig) -> InfoSection:
	var texts := elements.info
	var section := InfoSection.create(texts.elements_heading, InfoSection.Category.ELEMENTS)
	section.add(InfoLine.create(texts.elements_intro_text))
	for element_def in elements.elements:
		var values := {"name": element_def.display_name, "description": element_def.description}
		section.add(
			InfoLine.create(texts.element_line_format.format(values)).with_swatch(
				element_def.accent_color
			)
		)
	return section


static func _build_resistances(
	texts: ElementInfoConfig, scaling: EnemyScalingConfig, multipliers: EliteMultipliers
) -> InfoSection:
	var section := InfoSection.create(texts.resistances_heading, InfoSection.Category.ELEMENTS)
	section.add(InfoLine.create(texts.resistances_rule_text))
	var growth := {
		"start_tier": str(scaling.resistance_start_tier),
		"per_tier": _number(scaling.resistance_per_tier_percent),
		"elite_factor": _number(multipliers.resistance_factor),
		"cap": _number(scaling.resistance_cap_percent),
	}
	section.add(InfoLine.create(texts.resistances_growth_format.format(growth)))
	section.add(InfoLine.create(texts.resistances_marker_text))
	section.add(InfoLine.create(texts.factor_order_text))
	return section


static func _build_burn(
	texts: ElementInfoConfig, status: StatusEffectConfig, elements: ElementConfig
) -> InfoSection:
	var section := _create_condition(texts.burn_heading, Element.Kind.FIRE, elements)
	var values := {
		"seconds": _seconds(status.burn_duration_ms),
		"percent": _number(status.burn_base_damage_per_s_percent),
		"tick": _seconds(status.burn_tick_ms),
	}
	section.add(InfoLine.create(texts.burn_format.format(values)))
	section.add(InfoLine.create(texts.burn_talents_text))
	return section


static func _build_chill(
	texts: ElementInfoConfig, status: StatusEffectConfig, elements: ElementConfig
) -> InfoSection:
	var section := _create_condition(texts.chill_heading, Element.Kind.FROST, elements)
	var chill_values := {
		"life_percent": _number(EnemyChill.MAX_CHILL / status.chill_buildup_factor * PERCENT),
		"slow": _number(status.chill_max_slow_percent),
		"delay": _seconds(status.chill_decay_delay_ms),
		"decay": _number(EnemyChill.MAX_CHILL / status.chill_decay_per_s),
	}
	section.add(InfoLine.create(texts.chill_format.format(chill_values)))
	var freeze_values := {
		"seconds": _seconds(status.freeze_duration_ms),
		"elite_seconds": _seconds(status.freeze_duration_ms * status.freeze_elite_duration_factor),
		"immunity": _seconds(status.freeze_immunity_ms),
	}
	section.add(InfoLine.create(texts.freeze_format.format(freeze_values)))
	return section


static func _build_shock(
	texts: ElementInfoConfig, status: StatusEffectConfig, elements: ElementConfig
) -> InfoSection:
	var section := _create_condition(texts.shock_heading, Element.Kind.LIGHTNING, elements)
	var values := {
		"seconds": _seconds(status.shock_duration_ms),
		"percent": _number(status.shock_crit_damage_bonus_percent),
	}
	section.add(InfoLine.create(texts.shock_format.format(values)))
	section.add(InfoLine.create(texts.status_power_text))
	return section


static func _build_bosses(texts: ElementInfoConfig, status: StatusEffectConfig) -> InfoSection:
	var section := InfoSection.create(texts.boss_heading, InfoSection.Category.ELEMENTS)
	section.add(InfoLine.create(texts.boss_burn_shock_text))
	var values := {
		"life_percent":
		_number(roundf(EnemyChill.MAX_CHILL / status.boss_buildup_factor * PERCENT)),
		"seconds": _seconds(status.brittle_duration_ms),
		"percent": _number(status.brittle_damage_taken_percent),
		"lock": _seconds(status.brittle_immunity_ms),
	}
	section.add(InfoLine.create(texts.boss_frost_format.format(values)))
	return section


## Ein Abschnitt eines Zustands, die Überschrift in der Farbe seines Elements.
static func _create_condition(
	heading: String, kind: Element.Kind, elements: ElementConfig
) -> InfoSection:
	var section := InfoSection.create(heading, InfoSection.Category.ELEMENTS)
	var element_def := elements.get_element(kind)
	if element_def != null:
		section.with_heading_color(element_def.accent_color)
	return section


static func _seconds(milliseconds: float) -> String:
	return _number(milliseconds * SECONDS_PER_MS)


static func _number(number: float) -> String:
	return UpgradeStrengthTexts.format_number(number)
