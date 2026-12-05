class_name RuneDismantle
extends RefCounted
## Rune zerlegen (PRD Barriere/Schwarzglut/Verderben 5.1, Muster `RuneMerge`): Eine
## Unterstützungs-Rune ab `BlackEmberConfig.dismantle_min_level` aus dem Besitz wird zu Schwarzglut,
## auch eine verderbte (Einzelstück, Etappe 5).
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
		return _level_too_low(config)
	return _plan_ember(holdings.with_taken(rune_item_id, 1, game_content), null, game_content)


## Zerlegt die verderbte Rune mit dieser Instanz-ID aus dem Besitz (PRD 5.1: „Auch verderbte
## Runen lassen sich zerlegen“); ihre Daten verschwinden mit ihr. Es gilt dieselbe Mindeststufe.
## Fehlschlag wie `plan_dismantle`; RUNE_DISMANTLE_NOT_POSSIBLE auch für ein Stück, das in einem
## Stab steckt.
static func plan_dismantle_corrupted(
	holdings: ItemHoldings,
	corrupted_runes: CorruptedRunes,
	rune_instance_id: String,
	game_content: GameContent
) -> Outcome:
	var rune_entry := holdings.find_entry(rune_instance_id)
	var item: CorruptedRuneItemDef = null
	if rune_entry != null:
		item = game_content.get_item(rune_entry.item_id) as CorruptedRuneItemDef
	var config := game_content.runes.black_ember if game_content.runes != null else null
	if item == null or config == null or corrupted_runes.get_rune(rune_instance_id) == null:
		return Outcome.failure(
			ErrorCodes.RUNE_DISMANTLE_NOT_POSSIBLE,
			"Zerlegen lässt sich nur eine Unterstützungs-Rune aus dem Lager."
		)
	if item.level < config.dismantle_min_level:
		return _level_too_low(config)
	return _plan_ember(
		holdings.without_instance(rune_instance_id),
		corrupted_runes.without_rune(rune_instance_id),
		game_content
	)


## Die Schwarzglut zum Besitz ohne die Rune; RUNE_DISMANTLE_NO_SPACE, wenn sie nicht hineinpasst.
static func _plan_ember(
	taken: ItemHoldings, corrupted_after: CorruptedRunes, game_content: GameContent
) -> Outcome:
	var config := game_content.runes.black_ember
	var insertion := taken.with_material_added(
		config.item_id, config.dismantle_quantity, game_content
	)
	if insertion.leftover_count > 0:
		return Outcome.failure(
			ErrorCodes.RUNE_DISMANTLE_NO_SPACE,
			"Im Lager ist kein Platz für %s." % game_content.get_display_name(config.item_id)
		)
	return RuneDismantlePlan.create(
		insertion.holdings, config.item_id, config.dismantle_quantity, corrupted_after
	)


static func _level_too_low(config: BlackEmberConfig) -> Outcome:
	return Outcome.failure(
		ErrorCodes.RUNE_DISMANTLE_LEVEL_TOO_LOW,
		"Zerlegen lässt sich eine Rune erst ab Stufe %d." % config.dismantle_min_level
	)
