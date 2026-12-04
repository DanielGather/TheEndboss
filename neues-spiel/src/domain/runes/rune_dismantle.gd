class_name RuneDismantle
extends RefCounted
## Rune zerlegen (PRD Barriere/Schwarzglut/Verderben 5.1, Muster `RuneMerge`): Eine
## Unterstützungs-Rune ab `BlackEmberConfig.dismantle_min_level` aus dem Besitz wird zu Schwarzglut.
## Reine Entscheidung (Regel 5): Der Plan trägt den Besitz danach, `GameState` übernimmt ihn.


## Zerlegt eine Rune dieser Art (Item-ID). Erfolg ist ein `RuneDismantlePlan`. Fehlschlag, in
## dieser Reihenfolge: RUNE_DISMANTLE_NOT_POSSIBLE (keine Unterstützungs-Rune im Besitz),
## RUNE_DISMANTLE_LEVEL_TOO_LOW oder RUNE_DISMANTLE_NO_SPACE (kein Platz für die Schwarzglut).
static func plan_dismantle(
	holdings: ItemHoldings, rune_item_id: String, game_content: GameContent
) -> Outcome:
	var item := game_content.get_item(rune_item_id) as RuneItemDef
	var config := game_content.runes.black_ember if game_content.runes != null else null
	if (
		item == null
		or config == null
		or item.is_skill_rune()
		or holdings.count_of(rune_item_id) < 1
	):
		return Outcome.failure(
			ErrorCodes.RUNE_DISMANTLE_NOT_POSSIBLE,
			"Zerlegen lässt sich nur eine Unterstützungs-Rune aus dem Lager."
		)
	if item.level < config.dismantle_min_level:
		return Outcome.failure(
			ErrorCodes.RUNE_DISMANTLE_LEVEL_TOO_LOW,
			"Zerlegen lässt sich eine Rune erst ab Stufe %d." % config.dismantle_min_level
		)
	var taken := holdings.with_taken(rune_item_id, 1, game_content)
	var insertion := taken.with_material_added(
		config.item_id, config.dismantle_quantity, game_content
	)
	if insertion.leftover_count > 0:
		return Outcome.failure(
			ErrorCodes.RUNE_DISMANTLE_NO_SPACE,
			"Im Lager ist kein Platz für %s." % game_content.get_display_name(config.item_id)
		)
	return RuneDismantlePlan.create(insertion.holdings, config.item_id, config.dismantle_quantity)
