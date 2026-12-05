class_name RuneMerge
extends RefCounted
## Runen verschmelzen (PRD Stäbe/Runen/Passivbaum 5.8, Muster `EssenceMerge`): Mehrere gleiche
## Unterstützungs-Runen einer Stufe werden eine der nächsten. Das kostet Barren und gibt
## Juwelier-EP (`RuneConfig`). Reine Entscheidung (Regel 5): Der Plan trägt den Besitz danach,
## `GameState` übernimmt ihn.


## Verschmilzt einmal Runen dieser Art (Item-ID). Erfolg ist ein `RuneMergePlan`. Fehlschlag, in
## dieser Reihenfolge: RUNE_MERGE_CORRUPTED (eine verderbte Rune, ein Einzelstück),
## RUNE_MERGE_NOT_POSSIBLE (keine Unterstützungs-Rune oder zu wenige),
## RUNE_MERGE_TOP_LEVEL, RUNE_MERGE_MISSING_MATERIALS (die Barren fehlen) oder RUNE_MERGE_NO_SPACE.
## `is_free` (Runenmeister, `StaffRuneRules.free_merge`): Es kostet keine Barren.
static func plan_merge(
	holdings: ItemHoldings, rune_item_id: String, game_content: GameContent, is_free: bool = false
) -> Outcome:
	if game_content.get_item(rune_item_id) is CorruptedRuneItemDef:
		return Outcome.failure(
			ErrorCodes.RUNE_MERGE_CORRUPTED,
			"Eine verderbte Rune ist ein Einzelstück und lässt sich nicht verschmelzen."
		)
	var item := game_content.get_item(rune_item_id) as RuneItemDef
	var config := game_content.runes.config if game_content.runes != null else null
	if (
		item == null
		or config == null
		or item.is_skill_rune()
		or holdings.count_of(rune_item_id) < config.runes_per_merge
	):
		var needed := config.runes_per_merge if config != null else 0
		return Outcome.failure(
			ErrorCodes.RUNE_MERGE_NOT_POSSIBLE,
			"Zum Verschmelzen brauchst du %d gleiche Unterstützungs-Runen." % needed
		)
	if item.level >= config.max_level:
		return Outcome.failure(
			ErrorCodes.RUNE_MERGE_TOP_LEVEL, "Diese Rune hat schon die höchste Stufe."
		)
	var cost_quantity := 0 if is_free else config.merge_cost_quantity
	if holdings.count_of(config.merge_cost_item_id) < cost_quantity:
		return Outcome.failure(
			ErrorCodes.RUNE_MERGE_MISSING_MATERIALS,
			(
				"Zum Verschmelzen fehlt: %d × %s."
				% [
					config.merge_cost_quantity,
					game_content.get_display_name(config.merge_cost_item_id)
				]
			)
		)
	var result_item_id := RuneItemDef.support_item_id(item.get_rune_id(), item.level + 1)
	var taken := holdings.with_taken(rune_item_id, config.runes_per_merge, game_content)
	if cost_quantity > 0:
		taken = taken.with_taken(config.merge_cost_item_id, cost_quantity, game_content)
	var insertion := taken.with_material_added(result_item_id, 1, game_content)
	if insertion.leftover_count > 0:
		return Outcome.failure(
			ErrorCodes.RUNE_MERGE_NO_SPACE, "Im Lager ist kein Platz für die neue Rune."
		)
	return RuneMergePlan.create(insertion.holdings, result_item_id, config.merge_xp_reward)
