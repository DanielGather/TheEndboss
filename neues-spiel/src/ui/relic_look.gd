class_name RelicLook
extends RefCounted
## Wie ein Relikt im Lager aussieht und was sein Infokasten sagt (PRD_Sockel_Praegen 4.5; Wunsch von
## Daniel vom 20.11.2026): Rand und Name in der Farbe der Stufe, darunter Stufe und Sockel, die
## Beschreibung mit dem gewürfelten Wert, ggf. der Nachteil (rot) und die nötige Fähigkeit, dazu der
## Hinweis, dass es nur geprägt wirkt. Mit gehaltener Alt-Taste (`detail_lines`) je Wurf der
## mögliche Bereich und die Wurf-Qualität. Liefert einen `QualityLook`, den Raster und Infokasten
## schon kennen. Texte aus der `RelicVisualConfig`.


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
	look.detail_lines = detail_lines(relic, rolls_t, game_content)
	look.border_width_px = game_content.quality_config.grid_border_width_px
	return look


## Die Beschreibung mit dem gewürfelten Wert (ohne Bereich) und die nötige Fähigkeit; auch für die
## Vorbereitung und das Prägen.
static func describe_lines(
	relic: RelicDef, rolls_t: PackedFloat32Array, game_content: GameContent
) -> Array[String]:
	var visual := game_content.relics.visual
	var lines: Array[String] = [relic.describe(rolls_t)]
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


## Die Zeilen bei gehaltener Alt-Taste: je Wurf Name, Wert und möglicher Bereich, dann die
## Wurf-Qualität; ohne Wurf der Hinweis auf den festen Wert.
static func detail_lines(
	relic: RelicDef, rolls_t: PackedFloat32Array, game_content: GameContent
) -> Array[String]:
	var visual := game_content.relics.visual
	var lines: Array[String] = []
	if relic.rolls.is_empty():
		lines.append(visual.fixed_value_text)
		return lines
	var values := relic.get_values(rolls_t)
	for index in relic.rolls.size():
		var roll_def := relic.rolls[index]
		var parts := {
			"label": roll_def.label,
			"value": roll_def.format_value(values[index]),
			"range": roll_def.format_range(),
		}
		lines.append(visual.roll_detail_format.format(parts))
	lines.append(visual.format_roll_quality(relic.roll_quality(rolls_t)))
	return lines
