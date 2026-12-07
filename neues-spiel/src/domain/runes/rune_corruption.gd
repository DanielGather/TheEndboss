class_name RuneCorruption
extends RefCounted
## Rune verderben (PRD Barriere/Schwarzglut/Verderben 6.1, 6.2; Muster `RuneMerge`): Eine
## Unterstützungs-Rune aus dem Lager und Schwarzglut werden zu einer verderbten Rune, einem
## Einzelstück (`CorruptedRunes`), mit genau einem von fünf Ausgängen (`RuneCorruptionConfig`).
## Reine Entscheidung (Regel 5): Der Zufall kommt als Parameter, der Plan trägt den Besitz danach,
## `GameState` übernimmt ihn. Die Boni wirken erst ab Etappe 7.

## Die fünf Ausgänge.
enum Result { BONUS, OVERLOAD, TRANSFORM, NOTHING, SHATTER }


## Ob sich die Rune dieser Art (Item-ID) verderben lässt, ohne zu würfeln. Fehlschlag, in dieser
## Reihenfolge: RUNE_ALREADY_CORRUPTED (eine verderbte Rune), RUNE_CORRUPT_NOT_SUPPORT (keine
## Unterstützungs-Rune), RUNE_NOT_OWNED, RUNE_CORRUPT_NO_CURRENCY (zu wenig Schwarzglut) oder
## RUNE_CORRUPT_NO_SPACE (kein freies Feld im Lager für das Einzelstück). Der Platz wird für jeden
## Ausgang geprüft, auch wenn die Rune danach zerbricht: So hängt die Antwort nicht vom Wurf ab.
static func check_corrupt(
	holdings: ItemHoldings, rune_item_id: String, game_content: GameContent
) -> Outcome:
	var catalog := game_content.runes
	if catalog != null and catalog.get_corrupted_item(rune_item_id) != null:
		return Outcome.failure(ErrorCodes.RUNE_ALREADY_CORRUPTED, "Diese Rune ist schon verderbt.")
	var item := catalog.get_item(rune_item_id) if catalog != null else null
	if item == null or item.is_skill_rune() or catalog.corruption == null:
		return Outcome.failure(
			ErrorCodes.RUNE_CORRUPT_NOT_SUPPORT,
			"Verderben lässt sich nur eine Unterstützungs-Rune."
		)
	if holdings.count_of(rune_item_id) < 1:
		return Outcome.failure(ErrorCodes.RUNE_NOT_OWNED, "Diese Rune liegt nicht im Lager.")
	var ember_id := catalog.black_ember.item_id
	var cost := catalog.corruption.black_ember_cost
	if holdings.count_of(ember_id) < cost:
		return Outcome.failure(
			ErrorCodes.RUNE_CORRUPT_NO_CURRENCY,
			(
				"Zum Verderben fehlt: %d × %s."
				% [cost - holdings.count_of(ember_id), game_content.get_display_name(ember_id)]
			)
		)
	var piece_id := CorruptedRuneItemDef.item_id_for(item.get_rune_id(), item.level)
	return _store_piece(
		_take_inputs(holdings, rune_item_id, game_content), piece_id, "", game_content
	)


## Würfelt den Ausgang für diese Rune auf dieser Stufe, beim Zusatzbonus auch den Bonus und sein
## Element, bei der Umformung die neue Rune (gleich wahrscheinlich unter den übrigen).
static func roll(
	rune: SupportRuneDef, level: int, game_content: GameContent, rng: RandomNumberGenerator
) -> RuneCorruptionRoll:
	var config := game_content.runes.corruption
	var results: Array[Result] = []
	var weights := PackedFloat64Array()
	var weight_by_result: Dictionary[Result, int] = {
		Result.BONUS: config.bonus_weight,
		Result.OVERLOAD: config.overload_weight,
		Result.TRANSFORM: config.transform_weight,
		Result.NOTHING: config.nothing_weight,
		Result.SHATTER: config.shatter_weight,
	}
	for result in weight_by_result:
		if weight_by_result[result] > 0:
			results.append(result)
			weights.append(weight_by_result[result])
	var picked: Result = results[LootRoller.pick_weighted_index(weights, rng.randf())]
	match picked:
		Result.BONUS:
			var bonus := _pick_bonus(config, rng)
			var element := Element.Kind.NONE
			if not bonus.rolled_elements.is_empty():
				element = bonus.rolled_elements[rng.randi_range(
					0, bonus.rolled_elements.size() - 1
				)]
			return RuneCorruptionRoll.create(picked, rune.id, level, bonus.id, element)
		Result.OVERLOAD:
			var top := game_content.runes.config.max_item_level
			return RuneCorruptionRoll.create(picked, rune.id, mini(level + 1, top))
		Result.TRANSFORM:
			var others: Array[StringName] = []
			for other in game_content.runes.support_runes:
				if other != null and other.id != rune.id:
					others.append(other.id)
			return RuneCorruptionRoll.create(
				picked, others[rng.randi_range(0, others.size() - 1)], level
			)
	return RuneCorruptionRoll.create(picked, rune.id, level)


## Verdirbt einmal eine Rune dieser Art (Item-ID) aus dem Besitz. Erfolg ist ein
## `RuneCorruptionPlan`; Fehlschlag wie `check_corrupt` (dann wird nicht gewürfelt). Bei
## „Zerbricht“ sind Rune und Schwarzglut weg, sonst liegt die verderbte Rune unter
## `CorruptedRunes.next_instance_id()` im Lager. Mit `never_shatters` (Runenmeister,
## `StaffRuneRules.corruption_never_shatters`) wird „Zerbricht“ zu „Nichts“ (derselbe Wurf).
static func plan_corrupt(
	holdings: ItemHoldings,
	corrupted_runes: CorruptedRunes,
	rune_item_id: String,
	game_content: GameContent,
	rng: RandomNumberGenerator,
	never_shatters: bool = false
) -> Outcome:
	var check := check_corrupt(holdings, rune_item_id, game_content)
	if not check.is_ok:
		return check
	var item := game_content.runes.get_item(rune_item_id)
	var rolled := roll(item.support_rune, item.level, game_content, rng)
	if never_shatters and rolled.result == Result.SHATTER:
		rolled = RuneCorruptionRoll.create(Result.NOTHING, rolled.rune_id, rolled.level)
	var taken := _take_inputs(holdings, rune_item_id, game_content)
	if rolled.result == Result.SHATTER:
		return RuneCorruptionPlan.create(rolled, taken, corrupted_runes, "")
	var instance_id := corrupted_runes.next_instance_id()
	var stored := _store_piece(
		taken,
		CorruptedRuneItemDef.item_id_for(rolled.rune_id, rolled.level),
		instance_id,
		game_content
	)
	if not stored.is_ok:
		return stored
	return RuneCorruptionPlan.create(
		rolled,
		(stored as HoldingsAddition).holdings,
		corrupted_runes.with_new_rune(
			rolled.rune_id, rolled.level, rolled.bonus_id, rolled.bonus_element
		),
		instance_id
	)


## Dev-Werkzeug (Item-Geber, nur im Debug-Build; PRD Barriere/Schwarzglut/Verderben 7): ein Stück
## dieser Rune mit gewählter Stufe, Bonus und Element ins Lager, ohne Rune und Schwarzglut zu nehmen
## und ohne Wurf. Erfolg: ein `RuneCorruptionPlan` (Ausgang Zusatzbonus, Überladen über
## `RuneConfig.max_level`, sonst Nichts). Fehlschlag: RUNE_CORRUPT_NOT_SUPPORT (keine
## Unterstützungs-Rune), SAVE_INVALID_CORRUPTED_RUNES (Stufe außerhalb 1 bis `max_item_level`,
## unbekannter Bonus oder Element passt nicht – so ein Stück würde das Laden ablehnen) oder
## RUNE_CORRUPT_NO_SPACE.
static func plan_debug_piece(
	holdings: ItemHoldings,
	corrupted_runes: CorruptedRunes,
	rune_id: StringName,
	level: int,
	bonus_id: StringName,
	element: Element.Kind,
	game_content: GameContent
) -> Outcome:
	var catalog := game_content.runes
	if catalog == null or catalog.corruption == null or catalog.get_support_rune(rune_id) == null:
		return Outcome.failure(
			ErrorCodes.RUNE_CORRUPT_NOT_SUPPORT, "Keine Unterstützungs-Rune: %s" % rune_id
		)
	var bonus := catalog.corruption.get_bonus(bonus_id)
	var fits_bonus := (
		bonus.fits_element(element)
		if bonus != null
		else String(bonus_id).is_empty() and element == Element.Kind.NONE
	)
	if level < 1 or level > catalog.config.max_item_level or not fits_bonus:
		return Outcome.failure(
			ErrorCodes.SAVE_INVALID_CORRUPTED_RUNES,
			(
				"Ungültiges Stück: %s Stufe %d, Bonus „%s“, Element %d"
				% [rune_id, level, bonus_id, element]
			)
		)
	var result := Result.NOTHING
	if bonus != null:
		result = Result.BONUS
	elif level > catalog.config.max_level:
		result = Result.OVERLOAD
	var instance_id := corrupted_runes.next_instance_id()
	var stored := _store_piece(
		holdings, CorruptedRuneItemDef.item_id_for(rune_id, level), instance_id, game_content
	)
	if not stored.is_ok:
		return stored
	return RuneCorruptionPlan.create(
		RuneCorruptionRoll.create(result, rune_id, level, bonus_id, element),
		(stored as HoldingsAddition).holdings,
		corrupted_runes.with_new_rune(rune_id, level, bonus_id, element),
		instance_id
	)


## Der Besitz ohne die Rune und ohne die Schwarzglut.
static func _take_inputs(
	holdings: ItemHoldings, rune_item_id: String, game_content: GameContent
) -> ItemHoldings:
	var catalog := game_content.runes
	return holdings.with_taken(rune_item_id, 1, game_content).with_taken(
		catalog.black_ember.item_id, catalog.corruption.black_ember_cost, game_content
	)


## Legt das Stück ins Lager (`HoldingsAddition`); RUNE_CORRUPT_NO_SPACE ohne freies Feld.
static func _store_piece(
	holdings: ItemHoldings, piece_item_id: String, instance_id: String, game_content: GameContent
) -> Outcome:
	return holdings.add_equipment_to_storage(
		piece_item_id,
		instance_id,
		ErrorCodes.RUNE_CORRUPT_NO_SPACE,
		"Im Lager ist kein freies Feld für die verderbte Rune.",
		game_content
	)


## Ein Bonus: Die Gruppen teilen sich das Gewicht, innerhalb einer Gruppe gleich wahrscheinlich.
static func _pick_bonus(
	config: RuneCorruptionConfig, rng: RandomNumberGenerator
) -> CorruptionBonusDef:
	var group_sizes: Dictionary[bool, int] = {false: 0, true: 0}
	for bonus in config.bonuses:
		group_sizes[bonus.is_double_edged] += 1
	var candidates: Array[CorruptionBonusDef] = []
	var weights := PackedFloat64Array()
	for bonus in config.bonuses:
		var group_weight := (
			config.double_edged_bonus_weight
			if bonus.is_double_edged
			else config.common_bonus_weight
		)
		if group_weight > 0.0:
			candidates.append(bonus)
			weights.append(group_weight / group_sizes[bonus.is_double_edged])
	return candidates[LootRoller.pick_weighted_index(weights, rng.randf())]
