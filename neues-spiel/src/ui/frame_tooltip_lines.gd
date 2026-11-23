class_name FrameTooltipLines
extends RefCounted
## Die zusätzlichen Zeilen im Infokasten von Rahmen und Items im Rahmen (PRD Juwelier 9.3, seit
## PRD_Rahmen_Umrandung 3.3 mit Typen). Die Formate stehen in der `FrameUiConfig`, die Zahlen in der
## `FrameTypeConfig`; hier werden sie nur eingesetzt.


## Zeilen für einen Rahmen: Typ, Bonusfelder, Bonus des Typs, Bonus der vollen Fläche und dann der
## Stand ("6 / 9 belegt") im aktiven Raster oder der Hinweis, dass er im Lager nicht wirkt.
## `status` ist null im Lager.
static func for_frame(
	type_def: FrameTypeDef,
	shape: ItemShape,
	status: FrameStatus,
	type_config: FrameTypeConfig,
	ui_config: FrameUiConfig
) -> Array[String]:
	var lines: Array[String] = [
		ui_config.tooltip_type_format.format({"type": type_def.display_name}),
		ui_config.tooltip_bonus_cells_format % shape.get_bonus_cells().size(),
		(
			ui_config
			. tooltip_type_bonus_format
			. format(
				{
					"stats": describe_stats(type_def, ui_config),
					"percent": _format_percent(type_config.get_value_bonus(type_def)),
				}
			)
		),
		ui_config.tooltip_complete_bonus_format.format(
			{"percent": _format_percent(type_config.complete_bonus)}
		),
	]
	if status == null:
		lines.append(ui_config.tooltip_storage_hint)
	else:
		lines.append(ui_config.tooltip_fill_format % [status.filled_count, status.total_count])
	return lines


## Die Zeile für ein Item im Rahmen: "Kupferner Keilrahmen (Präzision): Krit-Chance +25 %", bei
## voller Fläche mit ihrem Bonus und "(voll)".
static func for_item_in_frame(
	frame_name: String, status: FrameStatus, type_config: FrameTypeConfig, ui_config: FrameUiConfig
) -> String:
	var percent := type_config.get_value_bonus(status.type_def)
	var format := ui_config.tooltip_in_frame_format
	if status.is_complete:
		percent += type_config.complete_bonus
		format = ui_config.tooltip_in_frame_complete_format
	return (
		format
		. format(
			{
				"frame": frame_name,
				"type": status.type_def.display_name,
				"stats": describe_stats(status.type_def, ui_config),
				"percent": _format_percent(percent),
			}
		)
	)


## Die Zeile für jedes Item, wenn das ganze aktive Raster umrahmt ist.
static func for_full_grid(type_config: FrameTypeConfig, ui_config: FrameUiConfig) -> String:
	return ui_config.tooltip_full_grid_format.format(
		{"percent": _format_percent(type_config.full_grid_bonus)}
	)


## Alle Typen für das "i" des Juweliers, je Name mit Chance und Wirkung:
## ["Leben (9,5 %)", "Leben +25 %"].
static func for_type_overview(
	type_config: FrameTypeConfig, ui_config: FrameUiConfig
) -> Array[Array]:
	var entries: Array[Array] = []
	for type_def in type_config.types:
		var chance := roundf(type_config.get_chance(type_def) * 1000.0) / 1000.0
		(
			entries
			. append(
				[
					ui_config.info_type_name_format.format(
						{
							"name": type_def.display_name,
							"chance": QualityRecipeLine.format_chance(chance)
						}
					),
					(
						ui_config
						. info_type_bonus_format
						. format(
							{
								"stats": describe_stats(type_def, ui_config),
								"percent": _format_percent(type_config.get_value_bonus(type_def)),
							}
						)
					),
				]
			)
		)
	return entries


## Die Regeln unter den Typen (Würfeln, volle Fläche, voll umrahmtes Raster).
static func for_type_rules(type_config: FrameTypeConfig, ui_config: FrameUiConfig) -> String:
	return (
		ui_config
		. info_types_rules
		. format(
			{
				"complete": _format_percent(type_config.complete_bonus),
				"full_grid": _format_percent(type_config.full_grid_bonus),
			}
		)
	)


## Die Namen der Werte eines Typs ("Krit-Chance und Krit-Schaden").
static func describe_stats(type_def: FrameTypeDef, ui_config: FrameUiConfig) -> String:
	var names: PackedStringArray = []
	for stat_key in type_def.stats:
		names.append(Stats.get_definition(stat_key).label)
	return ui_config.stats_joiner.join(names)


## Ein Anteil als Prozentzahl: 0.1 wird "10".
static func _format_percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)
