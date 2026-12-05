class_name FrameTooltipLines
extends RefCounted
## Die zusätzlichen Zeilen im Infokasten von Rahmen und Items im Rahmen (PRD Juwelier 9.3, seit
## PRD_Rahmen_Umrandung 3.3 mit Typen). Die Formate stehen in der `FrameUiConfig`, die Zahlen in der
## `FrameTypeConfig`; hier werden sie nur eingesetzt.


## Zeilen für einen Rahmen: Typ, Bonusfelder, Bonus des Typs (bei Weite und Nachwirkung je belegtem
## Feld), Bonus der vollen Fläche und dann der Stand ("6 / 9 belegt") im aktiven Raster oder der
## Hinweis, dass er im Lager nicht wirkt. `status` ist null im Lager.
static func for_frame(
	type_def: FrameTypeDef,
	shape: ItemShape,
	status: FrameStatus,
	type_config: FrameTypeConfig,
	ui_config: FrameUiConfig
) -> Array[String]:
	var bonus_format := ui_config.tooltip_type_bonus_format
	var complete_format := ui_config.tooltip_complete_bonus_format
	var bonus := type_config.get_value_bonus(type_def)
	if type_def.is_flat():
		bonus_format = ui_config.tooltip_type_flat_format
		complete_format = ui_config.tooltip_complete_flat_format
		bonus = type_def.flat_bonus_per_cell
	if type_def.is_flat_number():
		bonus_format = ui_config.tooltip_type_number_format
	var lines: Array[String] = [
		ui_config.tooltip_type_format.format({"type": type_def.display_name}),
		ui_config.tooltip_bonus_cells_format % shape.get_bonus_cells().size(),
		(
			bonus_format
			. format(
				{
					"stats": describe_stats(type_def, ui_config),
					"percent": _format_percent(bonus),
					"amount": UpgradeStrengthTexts.format_number(bonus),
				}
			)
		),
		complete_format.format({"percent": _format_percent(type_config.complete_bonus)}),
	]
	if status == null:
		lines.append(ui_config.tooltip_storage_hint)
	else:
		lines.append(ui_config.tooltip_fill_format % [status.filled_count, status.total_count])
	return lines


## Die Zeile für ein Item im Rahmen: "Kupferner Keilrahmen (Präzision): Krit-Chance +25 %", bei
## voller Fläche mit ihrem Bonus und "(voll)". Bei Weite und Nachwirkung steht dort, was der ganze
## Rahmen gerade gibt (je belegtem Feld).
static func for_item_in_frame(
	frame_name: String, status: FrameStatus, type_config: FrameTypeConfig, ui_config: FrameUiConfig
) -> String:
	var percent := type_config.get_value_bonus(status.type_def)
	var format := ui_config.tooltip_in_frame_format
	if status.is_complete:
		percent += type_config.complete_bonus
		format = ui_config.tooltip_in_frame_complete_format
	if status.type_def.is_flat():
		percent = type_config.get_flat_bonus(
			status.type_def, status.filled_count, status.is_complete
		)
	if status.type_def.is_flat_number():
		format = ui_config.tooltip_in_frame_number_format
		if status.is_complete:
			format = ui_config.tooltip_in_frame_number_complete_format
	return (
		format
		. format(
			{
				"frame": frame_name,
				"type": status.type_def.display_name,
				"stats": describe_stats(status.type_def, ui_config),
				"percent": _format_percent(percent),
				"amount": UpgradeStrengthTexts.format_number(percent),
			}
		)
	)


## Die Zeile für jedes Item, wenn das ganze aktive Raster umrahmt ist.
static func for_full_grid(type_config: FrameTypeConfig, ui_config: FrameUiConfig) -> String:
	return ui_config.tooltip_full_grid_format.format(
		{"percent": _format_percent(type_config.full_grid_bonus)}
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
