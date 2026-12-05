class_name EssenceEffectText
extends RefCounted
## Was eine Essenz über die Qualität hinaus bringt, als Zeilen (PRD Essenzen 2): Veredelung und
## Extra-Sockel. Die Zahlen kommen aus der `EssenceDef`, die Vorlagen aus der `EssenceConfig`;
## Pop-up der Schmiede und Regeln-Fenster zeigen dieselben Zeilen. Rein.


static func build_lines(essence: EssenceDef, config: EssenceConfig) -> Array[String]:
	var lines: Array[String] = []
	if essence == null:
		return lines
	if essence.refine_chance > 0.0:
		var is_sure := essence.refine_chance >= 1.0
		var refine_format := CountText.pick(
			essence.refine_stat_count,
			config.effect_refine_sure_one_format if is_sure else config.effect_refine_one_format,
			config.effect_refine_sure_format if is_sure else config.effect_refine_format
		)
		(
			lines
			. append(
				(
					refine_format
					. format(
						{
							"count": essence.refine_stat_count,
							"percent": roundi(essence.refine_bonus * 100.0),
							"chance": format_percent(essence.refine_chance),
						}
					)
				)
			)
		)
	if essence.extra_socket_two_chance > 0.0:
		lines.append(
			config.effect_socket_format.format(
				{"count": 2, "chance": format_percent(essence.extra_socket_two_chance)}
			)
		)
	if essence.extra_socket_one_chance > 0.0:
		lines.append(
			config.effect_socket_format.format(
				{"count": 1, "chance": format_percent(essence.extra_socket_one_chance)}
			)
		)
	return lines


## Eine Chance als Prozent im deutschen Format ("2,5 %").
static func format_percent(chance: float) -> String:
	return "%s %%" % String.num(chance * 100.0, 1).trim_suffix(".0").replace(".", ",")
