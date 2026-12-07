class_name WorkbenchSocketStep
extends WorkbenchStep
## „Sockel hinzufügen“ (PRD Item-Umschmieden 5.1): kostet Geisteressenz, 1, 2, 4, 8 je nach Sockel,
## bis höchstens 4. Ohne eigene Wahl; die Kosten nennt die Werkbank.


func get_cost(piece_id: String) -> Dictionary[String, int]:
	return GameState.get_socket_cost(piece_id)


func check(piece_id: String) -> Outcome:
	return GameState.check_add_socket(piece_id)


func run(piece_id: String) -> Outcome:
	return GameState.add_socket(piece_id)


func describe_result(plan: ReforgePlan) -> String:
	return (
		ui_config
		. result_socket_format
		. format(
			{
				"before": str(plan.affixes_before.socket_count),
				"after": str(plan.affixes_after.socket_count),
			}
		)
	)
