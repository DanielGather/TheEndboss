class_name GearAffixLines
extends RefCounted
## Die Zeilen eines gewürfelten Stücks für alle Anzeigen (PRD Item-Affixe 7), eine Quelle für
## Infokasten und Detail-Fenster. Vorne steht der Wert, der wirkt (Wurf mal Qualität mal Rahmen, wie
## `StatCalculator.scale_item_stats`), dahinter Tier, der Bereich des Wurfs und die Aufschläge von
## Qualität (ab Gut) und Rahmen: „Leben +42,78 (T2, 30–39 · +20 % Qualität · +15 % Rahmen)“ (Daniel
## 07.12.: der Endwert muss klar im Infokasten stehen). Beim Grundwert ist der Bereich mal
## `base_value_factor`, damit Wurf und Bereich immer zusammenpassen. Der Rahmen verstärkt nur
## Charakterwerte; die Zeile zum Rahmen selbst bleibt. Effekt-Affixe stehen als Satz („+6 %
## Frostschaden“), Stückzahl-Affixe ohne Tier, Bereich, Qualität und Rahmen (wie im Kampf,
## `GearAffixEffects`). Texte und Farben aus der `GearAffixConfig`. Rein (Regel 5).


## Grundwert und Affixe des Stücks, der Grundwert zuerst. Unbekannte Affixe fehlen.
## `quality_factor` ist der Faktor der Qualität des Stücks (`QualityConfig.get_stat_factor`),
## `frame_bonus` der Rahmenbonus der Instanz je Wert (`FrameBonusResult.get_stat_bonus`, `null` =
## keiner).
static func build(
	item_affixes: ItemAffixes,
	config: GearAffixConfig,
	quality_factor: float = 1.0,
	frame_bonus: StatBlock = null
) -> Array[GearAffixLine]:
	var lines: Array[GearAffixLine] = []
	for rolled in item_affixes.get_all():
		var is_base_value := rolled == item_affixes.base_value
		var line := build_line(rolled, is_base_value, config, quality_factor, frame_bonus)
		if line != null:
			lines.append(line)
	return lines


## Die Zeile eines Platzes; `null` für einen unbekannten Affix.
static func build_line(
	rolled: RolledAffix,
	is_base_value: bool,
	config: GearAffixConfig,
	quality_factor: float = 1.0,
	frame_bonus: StatBlock = null
) -> GearAffixLine:
	var affix := config.get_affix(rolled.affix_id)
	if affix == null:
		return null
	var line := GearAffixLine.new()
	line.affix_id = rolled.affix_id
	line.tier = rolled.tier
	line.is_base_value = is_base_value
	line.is_effect = not affix is StatGearAffixDef
	line.roll_value = GearAffixValues.get_value(rolled, is_base_value, config)
	line.value = line.roll_value
	line.range_min = line.roll_value
	line.range_max = line.roll_value
	if not affix.has_tiers():
		line.text = describe_value(affix, line.value, config)
		return line
	var frame_part := _frame_bonus_of(affix, frame_bonus)
	line.value = line.roll_value * quality_factor * (1.0 + frame_part)
	line.text = describe_value(affix, line.value, config)
	line.range_min = GearAffixValues.get_value(
		RolledAffix.create(rolled.affix_id, rolled.tier, 0.0), is_base_value, config
	)
	line.range_max = GearAffixValues.get_value(
		RolledAffix.create(rolled.affix_id, rolled.tier, 1.0), is_base_value, config
	)
	line.tier_color = config.get_tier_color(rolled.tier)
	var has_quality := quality_factor > 1.0
	var template := config.quality_tier_format if has_quality else config.tier_format
	line.tier_text = (
		template
		. format(
			{
				"tier": str(rolled.tier),
				"min": format_range_number(affix, line.range_min),
				"max": format_range_number(affix, line.range_max),
				"quality": _format_number((quality_factor - 1.0) * 100.0),
				"frame": _describe_frame(frame_part, config),
			}
		)
	)
	return line


## Der Text eines Werts dieses Affixes: ein Charakterwert als "Leben +31", ein Effekt als Satz aus
## seiner `description` ("+6 % Frostschaden"), eine Stückzahl in Einzahl oder Mehrzahl ("+1
## Geschoss", "+2 Geschosse"). Auch für summierte Werte (Charakter-Fenster, „Weitere Boni“).
static func describe_value(affix: GearAffixDef, value: float, config: GearAffixConfig) -> String:
	var stat_affix := affix as StatGearAffixDef
	if stat_affix != null:
		var definition := Stats.get_definition(stat_affix.stat_key)
		return config.stat_line_format.format(
			{"name": affix.display_name, "value": Stats.format_bonus_value(definition, value)}
		)
	var count_affix := affix as CountGearAffixDef
	if count_affix != null:
		var template := CountText.pick(
			value, count_affix.description, count_affix.description_plural
		)
		return template.format({"w": str(roundi(value))})
	return affix.description.format({"w": _format_number(value)})


## Der Rahmenbonus auf den Wert dieses Affixes (0,15 = +15 %): nur Charakterwerte, wie in den
## Endwerten.
static func _frame_bonus_of(affix: GearAffixDef, frame_bonus: StatBlock) -> float:
	var stat_affix := affix as StatGearAffixDef
	if stat_affix == null or frame_bonus == null:
		return 0.0
	return frame_bonus.get_value(stat_affix.stat_key)


## „ · +15 % Rahmen“ in der Klammer, leer ohne Rahmenbonus.
static func _describe_frame(frame_part: float, config: GearAffixConfig) -> String:
	if frame_part <= 0.0:
		return ""
	return config.frame_format.format({"frame": _format_number(frame_part * 100.0)})


## Eine Grenze des Bereichs in der Einheit, in der der Wert dasteht: Anteile als Prozentzahl
## (0,024 → "2,4"), alles andere als Zahl, ohne Einheit.
static func format_range_number(affix: GearAffixDef, number: float) -> String:
	var stat_affix := affix as StatGearAffixDef
	if (
		stat_affix != null
		and Stats.get_definition(stat_affix.stat_key).format == Stats.StatFormat.PERCENT
	):
		return _format_number(number * 100.0)
	return _format_number(number)


## Eine Zahl mit höchstens zwei Nachkommastellen und Komma ("5,5", "30").
static func _format_number(number: float) -> String:
	return Stats.format_stat_value(Stats.StatFormat.NUMBER, number).replace(".", ",")
