class_name SalvageYieldText
extends RefCounted
## Der Ertrag des Einschmelzens als Text (PRD Einschmelzen 3.4, 3.5): erst die Barren, dann die
## Essenzen. Die Vorlagen stehen in der `SalvageUiConfig`.


## Eine Zeile je Teil: "1× Kupferbarren", "1× Kleine Essenz".
static func build_lines(
	salvage_yield: SalvageYield, game_content: GameContent, ui_config: SalvageUiConfig
) -> Array[String]:
	var lines: Array[String] = []
	for materials: Dictionary[String, int] in [salvage_yield.ingots, salvage_yield.essences]:
		for item_id in materials:
			lines.append(
				ui_config.material_format.format(
					{"count": materials[item_id], "name": game_content.get_display_name(item_id)}
				)
			)
	return lines


## Alle Teile in einer Zeile, mit dem Trenner der Config.
static func build_line(
	salvage_yield: SalvageYield, game_content: GameContent, ui_config: SalvageUiConfig
) -> String:
	return ui_config.yield_separator.join(build_lines(salvage_yield, game_content, ui_config))
