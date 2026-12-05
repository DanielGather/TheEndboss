class_name FrameTypeTexts
extends RefCounted
## Die Texte zu Rahmen-Typen für das Regeln-Fenster (Seite „Rahmen“) und das „i“ des Juweliers
## (Daniel 23.11.2026): Regeln mit den echten Boni und je Typ Name mit Würfel-Chance und Wirkung.
## Zahlen und Vorlagen aus der `FrameTypeConfig`; rein.


## Die Regeln mit eingesetzten Boni.
static func build_rules(config: FrameTypeConfig) -> Array[String]:
	var values := {
		"single": format_percent(config.single_stat_bonus),
		"double": format_percent(config.double_stat_bonus),
		"complete": format_percent(config.complete_bonus),
		"full_grid": format_percent(config.full_grid_bonus),
	}
	var lines: Array[String] = []
	for rule_line in config.info_rules_lines:
		lines.append(rule_line.format(values))
	return lines


## Je Typ Name mit Chance und Wirkung: ["Leben (9,5 %)", "Leben +25 %"].
static func build_type_entries(config: FrameTypeConfig) -> Array[Array]:
	var entries: Array[Array] = []
	for type_def in config.types:
		var names: PackedStringArray = []
		for stat_key in type_def.stats:
			names.append(Stats.get_definition(stat_key).label)
		var name_text := (
			config
			. info_type_name_format
			. format(
				{
					"name": type_def.display_name,
					"chance": format_percent(roundf(config.get_chance(type_def) * 1000.0) / 1000.0),
				}
			)
		)
		var bonus_format := config.info_type_bonus_format
		var bonus := config.get_value_bonus(type_def)
		if type_def.is_flat():
			bonus_format = config.info_type_flat_format
			bonus = type_def.flat_bonus_per_cell
		var bonus_text := bonus_format.format(
			{"stats": config.info_stats_joiner.join(names), "percent": format_percent(bonus)}
		)
		if type_def.is_flat_number():
			bonus_text = (
				config
				. info_type_flat_number_format
				. format(
					{
						"stats": config.info_stats_joiner.join(names),
						"amount": UpgradeStrengthTexts.format_number(bonus),
					}
				)
			)
		entries.append([name_text, bonus_text])
	return entries


## Ein Anteil als Prozentzahl im deutschen Format: 0.095 wird "9,5", 0.25 wird "25".
static func format_percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)
