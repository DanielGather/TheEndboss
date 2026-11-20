class_name RelicLook
extends RefCounted
## Wie ein Relikt im Lager aussieht und was sein Infokasten sagt (PRD_Sockel_Praegen 4.5): Rand und
## Name in der Farbe der Stufe, darunter Stufe und Sockel, die Beschreibung mit den gewürfelten
## Zahlen und dem Bereich in Klammern, die Wurf-Qualität, ggf. die nötige Fähigkeit und der Hinweis,
## dass es nur geprägt wirkt. Liefert einen `QualityLook`, den Raster und Infokasten schon kennen.
## Texte aus der `RelicVisualConfig`.


static func create(
	relic: RelicDef, rolls_t: PackedFloat32Array, game_content: GameContent
) -> QualityLook:
	var visual := game_content.relics.visual
	var look := QualityLook.new()
	look.color = visual.get_tier_color(relic.tier)
	look.name_text = relic.display_name
	look.lines.append(
		(
			"%s · %s"
			% [
				visual.get_tier_name(relic.tier),
				visual.socket_cost_format.format({"count": str(relic.socket_cost())})
			]
		)
	)
	look.lines.append_array(describe_lines(relic, rolls_t, game_content))
	var drawback := relic.describe_drawback(rolls_t)
	if not drawback.is_empty():
		look.lines.append(drawback)
		look.danger_lines.append(drawback)
	look.lines.append(visual.unminted_text)
	look.border_width_px = game_content.quality_config.grid_border_width_px
	return look


## Beschreibung mit Werten und Bereich, Wurf-Qualität (ohne Würfe keine) und die nötige Fähigkeit;
## auch für Sockel-Zeilen und das Prägen.
static func describe_lines(
	relic: RelicDef, rolls_t: PackedFloat32Array, game_content: GameContent
) -> Array[String]:
	var visual := game_content.relics.visual
	var lines: Array[String] = [relic.describe(rolls_t, true)]
	if not relic.rolls.is_empty():
		lines.append(visual.format_roll_quality(relic.roll_quality(rolls_t)))
	if relic.requires_ability:
		lines.append(
			visual.requires_ability_format.format(
				{"ability": visual.get_ability_name(relic.required_ability)}
			)
		)
	if not relic.required_upgrade_id.is_empty():
		lines.append(
			visual.requires_ability_format.format({"ability": relic.required_upgrade_name})
		)
	return lines
