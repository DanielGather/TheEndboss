class_name PassiveBonusText
extends RefCounted
## Die Boni eines Knotens des Passivbaums als Zeilen („+10 % Kritische Trefferchance“, „-40 %
## Leben“): erst die flachen Boni im Format ihres Werts, dann die Prozent-Boni in Prozent. Eine
## Stelle für den Infokasten des Baums und das Regeln-Fenster (Regel 12).


## `line_format` mit den Platzhaltern `{value}` (mit Vorzeichen) und `{stat}`. Werte von 0 fehlen.
static func build_lines(
	stats: StatBlock, percent_stats: StatBlock, line_format: String
) -> Array[String]:
	var lines: Array[String] = []
	for definition in Stats.get_definitions():
		var value := stats.get_value(definition.key)
		if value != 0.0:
			lines.append(_line(line_format, definition, definition.format, value))
	for definition in Stats.get_definitions():
		var percent := percent_stats.get_value(definition.key)
		if percent != 0.0:
			lines.append(_line(line_format, definition, Stats.StatFormat.PERCENT, percent))
	return lines


static func _line(
	line_format: String, definition: StatDefinition, value_format: Stats.StatFormat, value: float
) -> String:
	var sign_prefix := "+" if value > 0.0 else ""
	return (
		line_format
		. format(
			{
				"stat": definition.label,
				"value": sign_prefix + Stats.format_stat_value(value_format, value),
			}
		)
	)
