class_name WorkbenchAfterglowStep
extends WorkbenchStep
## „Nachglühen“ (PRD Boss-Ressourcen und Unikate 4.1): 1 Höllenfunke würfelt die Werte aller Plätze
## in ihrem Tier neu; Affixe und Tiers bleiben. Im Schauspiel brennen alle Zeilen samt Grundwert in
## Warlock-Violett ab und erscheinen neu; ein hohes Tier bekommt keinen eigenen Glanz, weil sich die
## Tiers nicht ändern.


func describe(_piece_id: String) -> Array[String]:
	return [ui_config.afterglow_keeps_text] as Array[String]


func get_cost(_piece_id: String) -> Dictionary[String, int]:
	return BossReforge.get_resource_cost(
		GameState.game_content.reforge_config.afterglow_item_id, GameState.game_content
	)


func check(piece_id: String) -> Outcome:
	return GameState.check_afterglow(piece_id)


func run(piece_id: String) -> Outcome:
	return GameState.afterglow(piece_id)


func describe_result(_plan: ReforgePlan) -> String:
	return ui_config.result_afterglow_text


func get_show_style(plan: ReforgePlan) -> WorkbenchShowStyle:
	var rows: Array[int] = []
	rows.assign(range(plan.affixes_after.affixes.size() + 1))
	return WorkbenchShowStyle.create(
		action.accent_color, SoundEvent.Id.REFORGE_AFTERGLOW, rows, [] as Array[int], false
	)
