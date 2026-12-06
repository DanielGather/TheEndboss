class_name GearAffixLines
extends RefCounted
## Die Zeilen eines gewürfelten Stücks für alle Anzeigen (PRD Item-Affixe 7), eine Quelle für
## Infokasten und Detail-Fenster. Eine Zeile zeigt den rohen Wurf mit Tier und dem Bereich dieses
## Tiers, „Leben +31 (T2, 30–39)“; beim Grundwert ist der Bereich mal `base_value_factor`, damit
## Wert und Bereich immer zusammenpassen. Die Qualität steckt nicht in der Zeile, sie hat im
## Infokasten ihre eigene Zeile (Etappe 10, NOTES). Effekt-Affixe stehen als Satz („+6 %
## Frostschaden“), Stückzahl-Affixe ohne Tier und Bereich. Texte und Farben aus der
## `GearAffixConfig`. Rein (Regel 5).


## Grundwert und Affixe des Stücks, der Grundwert zuerst. Unbekannte Affixe fehlen.
static func build(item_affixes: ItemAffixes, config: GearAffixConfig) -> Array[GearAffixLine]:
	var lines: Array[GearAffixLine] = []
	for rolled in item_affixes.get_all():
		var line := build_line(rolled, rolled == item_affixes.base_value, config)
		if line != null:
			lines.append(line)
	return lines


## Die Zeile eines Platzes; `null` für einen unbekannten Affix.
static func build_line(
	rolled: RolledAffix, is_base_value: bool, config: GearAffixConfig
) -> GearAffixLine:
	var affix := config.get_affix(rolled.affix_id)
	if affix == null:
		return null
	var line := GearAffixLine.new()
	line.affix_id = rolled.affix_id
	line.tier = rolled.tier
	line.is_base_value = is_base_value
	line.is_effect = not affix is StatGearAffixDef
	line.value = GearAffixValues.get_value(rolled, is_base_value, config)
	line.text = describe_value(affix, line.value, config)
	line.range_min = line.value
	line.range_max = line.value
	if not affix.has_tiers():
		return line
	line.range_min = GearAffixValues.get_value(
		RolledAffix.create(rolled.affix_id, rolled.tier, 0.0), is_base_value, config
	)
	line.range_max = GearAffixValues.get_value(
		RolledAffix.create(rolled.affix_id, rolled.tier, 1.0), is_base_value, config
	)
	line.tier_color = config.get_tier_color(rolled.tier)
	line.tier_text = (
		config
		. tier_format
		. format(
			{
				"tier": str(rolled.tier),
				"min": _format_range_number(affix, line.range_min),
				"max": _format_range_number(affix, line.range_max),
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


## Eine Grenze des Bereichs in der Einheit, in der der Wert dasteht: Anteile als Prozentzahl
## (0,024 → "2,4"), alles andere als Zahl, ohne Einheit.
static func _format_range_number(affix: GearAffixDef, number: float) -> String:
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
