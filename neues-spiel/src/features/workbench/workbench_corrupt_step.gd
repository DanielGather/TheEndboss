class_name WorkbenchCorruptStep
extends WorkbenchStep
## „Verderben“ (PRD Item-Umschmieden 6): kostet 1 Schwarzglut und endet in genau einem von fünf
## Ausgängen. Vorher stehen die Ausgänge mit Chance und Wirkung und das Fenster des dritten Affixes;
## die Werkbank fragt jedes Mal nach, weil es sich nicht rückgängig machen lässt.


func describe(piece_id: String) -> Array[String]:
	var corruption := GameState.game_content.reforge_config.corruption
	var lines: Array[String] = []
	for result: ItemCorruption.Result in ItemCorruption.Result.values():
		(
			lines
			. append(
				(
					ui_config
					. corrupt_chance_line_format
					. format(
						{
							"outcome": corruption.get_outcome_name(result),
							"percent": format_percent(corruption.get_chance(result)),
							"description": corruption.get_outcome_description(result),
						}
					)
				)
			)
		)
	var piece := GameState.save_data.meta_progression.gear.get_affixes(piece_id)
	if piece != null:
		var window := ItemCorruption.get_third_affix_window(piece, GameState.game_content)
		lines.append(ui_config.corrupt_window_format.format({"window": describe_window(window)}))
	return lines


func get_cost(_piece_id: String) -> Dictionary[String, int]:
	return GameState.get_item_corruption_cost()


func check(piece_id: String) -> Outcome:
	return GameState.check_item_corruption(piece_id)


func run(piece_id: String) -> Outcome:
	return GameState.corrupt_item(piece_id)


func needs_confirmation(_piece_id: String) -> bool:
	return true


func get_confirmation_text(_piece_id: String) -> String:
	return ui_config.corrupt_confirm_text


func get_confirm_button_text() -> String:
	return action.display_name


func describe_result(plan: ReforgePlan) -> String:
	var corruption := GameState.game_content.reforge_config.corruption
	var result := (plan as ItemCorruptionPlan).result
	return (
		ui_config
		. result_corruption_format
		. format(
			{
				"outcome": corruption.get_outcome_name(result),
				"description": corruption.get_outcome_description(result),
			}
		)
	)
