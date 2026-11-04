class_name FrameTooltipLines
extends RefCounted
## Die zusätzlichen Zeilen im Infokasten von Rahmen und Items im Rahmen (PRD Juwelier 9.3). Die
## Formate stehen in der `FrameUiConfig`; hier werden nur Zahlen eingesetzt.


## Zeilen für einen Rahmen: Bonusfelder, Platzierungs- und Vollständigkeitsbonus und dann der Stand
## ("6 / 9 belegt") im aktiven Raster oder der Hinweis, dass er im Lager nicht wirkt. `status` ist
## null im Lager.
static func for_frame(
	frame: FrameDef, shape: ItemShape, status: FrameStatus, ui_config: FrameUiConfig
) -> Array[String]:
	var lines: Array[String] = [
		ui_config.tooltip_bonus_cells_format % shape.get_bonus_cells().size(),
		ui_config.tooltip_item_bonus_format % _format_percent(frame.item_bonus),
		ui_config.tooltip_complete_bonus_format % _format_percent(frame.complete_item_bonus),
	]
	if status == null:
		lines.append(ui_config.tooltip_storage_hint)
	else:
		lines.append(ui_config.tooltip_fill_format % [status.filled_count, status.total_count])
	return lines


## Die Zeile für ein Item im Rahmen: "Kupferner Keilrahmen: +10 %" oder bei vollem Rahmen
## "+20 % (voll)". `multiplier` ist der Faktor aus `FrameBonusResult` (1.1 = +10 %).
static func for_item_in_frame(
	frame_name: String, multiplier: float, is_complete: bool, ui_config: FrameUiConfig
) -> Array[String]:
	var format := (
		ui_config.tooltip_in_frame_complete_format
		if is_complete
		else ui_config.tooltip_in_frame_format
	)
	var lines: Array[String] = [format % [frame_name, _format_percent(multiplier - 1.0)]]
	return lines


## Ein Anteil als Prozentzahl: 0.1 wird "10".
static func _format_percent(fraction: float) -> String:
	return UpgradeStrengthTexts.format_number(roundf(fraction * 10000.0) / 100.0)
