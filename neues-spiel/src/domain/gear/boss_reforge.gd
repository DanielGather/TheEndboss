class_name BossReforge
extends RefCounted
## Die Schritte der Werkbank mit Boss-Ressourcen (PRD Boss-Ressourcen und Unikate 4): Nachglühen
## (Höllenfunke), Festhalten (Frostsiegel), Übertragen (Gebundene Seele) und Auswählen (Verbotene
## Seite). Jeder verbraucht 1 seiner Ressource (`ReforgeConfig.boss_resource_cost`) und geht nur an
## Rüstung und Schmuck mit Affixen, nicht an verderbten Stücken, Stäben und Rahmen
## (`check_affix_step`). Reine Entscheidung (Regel 5) wie `ItemReforge`: `check_*` würfelt nie,
## `plan_*` würfelt und liefert einen `ReforgePlan`, `ItemReforge.apply` übernimmt ihn.


## Was ein Schritt mit dieser Ressource kostet (Item-ID → Menge, PRD 4.1: 1). Leer ohne Config.
static func get_resource_cost(
	resource_item_id: String, content: GameContent
) -> Dictionary[String, int]:
	var cost: Dictionary[String, int] = {}
	if content.reforge_config != null:
		cost[resource_item_id] = content.reforge_config.boss_resource_cost
	return cost


## Darf ein Schritt mit Boss-Ressource dieses Stück verändern? Fehlschlag, in dieser Reihenfolge:
## REFORGE_NOT_REFORGEABLE (nicht im Besitz, keine gewürfelten Werte – Stab, Rahmen – oder
## unbekannte Herkunft), REFORGE_ITEM_CORRUPTED.
##
## Unikate (Item-Umbau Teil 3, Etappe 4): Hier kommt ihre Sperre hin, damit alle vier Schritte sie
## haben; Neu würfeln (`ItemReforge.check_reroll`) und Verderben (`ItemCorruption.check_corrupt`)
## brauchen sie dort ebenfalls.
static func check_affix_step(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var piece_check := ItemReforge.check_piece(holdings, gear, instance_id, content)
	if not piece_check.is_ok:
		return piece_check
	if gear.get_affixes(instance_id).is_corrupted:
		return Outcome.failure(
			ErrorCodes.REFORGE_ITEM_CORRUPTED, "Das Stück ist verderbt; seine Affixe stehen fest."
		)
	return Outcome.success()


## Ob sich die Würfe dieses Stücks mit einem Höllenfunken neu würfeln lassen. Fehlschlag wie
## `check_affix_step`, dann REFORGE_NO_MATERIAL (kein Höllenfunke).
static func check_afterglow(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var step_check := check_affix_step(holdings, gear, instance_id, content)
	if not step_check.is_ok:
		return step_check
	return ItemReforge.check_cost(
		holdings, get_resource_cost(content.reforge_config.afterglow_item_id, content), content
	)


## Nachglühen (PRD 4.1): Jeder Platz mit Tier (Grundwert und Affixe) bekommt einen neuen Wurf in
## seinem Tier, in dieser Reihenfolge; Affixe und Tiers bleiben, Stückzahl-Affixe auch. Der neue Wurf
## kann schlechter sein. Fehlschlag wie `check_afterglow`.
static func plan_afterglow(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_afterglow(holdings, gear, instance_id, content)
	if not check.is_ok:
		return check
	var piece := gear.get_affixes(instance_id)
	var base := _reroll_value(piece.base_value, rng)
	var affixes: Array[RolledAffix] = []
	for rolled in piece.affixes:
		affixes.append(_reroll_value(rolled, rng))
	var cost := get_resource_cost(content.reforge_config.afterglow_item_id, content)
	return ReforgePlan.create(
		instance_id,
		ItemReforge.pay(holdings, cost, content),
		piece,
		piece.with_values(base, affixes)
	)


## Was Festhalten mit dieser Essenz kostet: die Kosten des Neu würfelns (Essenz und Barren der
## Herkunft) und 1 Frostsiegel. Leer, wenn das Stück nicht umschmiedbar ist.
static func get_hold_cost(
	gear: GearAffixStore, instance_id: String, essence_item_id: String, content: GameContent
) -> Dictionary[String, int]:
	var cost := ItemReforge.get_reroll_cost(gear, instance_id, essence_item_id, content)
	if cost.is_empty():
		return cost
	cost.merge(get_resource_cost(content.reforge_config.hold_item_id, content))
	return cost


## Ob sich das Stück mit dieser Essenz neu würfeln lässt, während der Affix auf `held_index` bleibt.
## Fehlschlag, in dieser Reihenfolge: wie `check_affix_step`, REFORGE_INVALID_PLACE (kein Affix an
## dieser Stelle), REFORGE_NO_ESSENCE, REFORGE_NO_MATERIAL (Barren oder Frostsiegel).
static func check_hold(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	essence_item_id: String,
	held_index: int,
	content: GameContent
) -> Outcome:
	var step_check := check_affix_step(holdings, gear, instance_id, content)
	if not step_check.is_ok:
		return step_check
	var place_check := _check_place(gear.get_affixes(instance_id), held_index)
	if not place_check.is_ok:
		return place_check
	var essence := content.essence_config.get_essence(essence_item_id)
	if essence == null or holdings.count_of(essence_item_id) < 1:
		return Outcome.failure(
			ErrorCodes.REFORGE_NO_ESSENCE, "Zum Neu würfeln fehlt eine Essenz dieser Stufe."
		)
	return ItemReforge.check_cost(
		holdings, get_hold_cost(gear, instance_id, essence_item_id, content), content
	)


## Festhalten (PRD 4.1): Der Affix auf `held_index` bleibt samt Tier und Wurf an seiner Stelle; die
## übrigen Plätze werden neu gezogen wie beim Neu würfeln (Fenster der Essenz, Herkunfts-Grenze,
## Stückzahl-Affixe nur mit Herkunft und Essenz), nie der Grundwert und nie der festgehaltene Affix.
## Fehlschlag wie `check_hold`.
static func plan_hold(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	essence_item_id: String,
	held_index: int,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_hold(holdings, gear, instance_id, essence_item_id, held_index, content)
	if not check.is_ok:
		return check
	var piece := gear.get_affixes(instance_id)
	var held := piece.affixes[held_index]
	var essence := content.essence_config.get_essence(essence_item_id)
	var source := GearOrigin.find_source(piece.origin_id, content)
	var allowed_count_ids: Array[StringName] = []
	for affix_id in source.get_count_affix_ids():
		if essence.count_affix_ids.has(affix_id):
			allowed_count_ids.append(affix_id)
	var new_affixes := GearRoll.roll_affix_places(
		content.gear_affixes.get_pool(ItemReforge.get_slot(holdings, instance_id, content)),
		[piece.base_value.affix_id, held.affix_id] as Array[StringName],
		allowed_count_ids,
		essence.get_tier_window(),
		content.reforge_config.better_tier_weight_factor,
		source.get_best_tier(),
		GearAffixConfig.AFFIXES_PER_PIECE - 1,
		content.gear_affixes,
		rng
	)
	new_affixes.insert(mini(held_index, new_affixes.size()), held)
	var cost := get_hold_cost(gear, instance_id, essence_item_id, content)
	return ReforgePlan.create(
		instance_id,
		ItemReforge.pay(holdings, cost, content),
		piece,
		piece.with_values(piece.base_value, new_affixes)
	)


## Ob der Affix auf `source_index` der Quelle auf den Platz `target_index` des Ziels wandern darf.
## Fehlschlag, in dieser Reihenfolge: wie `check_affix_step` für das Ziel,
## REFORGE_TRANSFER_SAME_PIECE, wie `check_affix_step` für die Quelle, REFORGE_TRANSFER_WRONG_TYPE
## (andere Item-Art), REFORGE_TRANSFER_SOURCE_HAS_RELICS (geprägtes Relikt in der Quelle),
## REFORGE_INVALID_PLACE, REFORGE_TRANSFER_AFFIX_TAKEN (das Ziel trägt den Affix schon als
## Grundwert oder auf einem anderen Platz), REFORGE_TRANSFER_COUNT_NOT_ALLOWED (Stückzahl-Affix,
## den die Herkunft des Ziels nicht fallen lässt), REFORGE_NO_MATERIAL (keine Gebundene Seele).
static func check_transfer(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	relics: RelicHoldings,
	target_id: String,
	source_id: String,
	source_index: int,
	target_index: int,
	content: GameContent
) -> Outcome:
	var target_check := check_affix_step(holdings, gear, target_id, content)
	if not target_check.is_ok:
		return target_check
	if source_id == target_id:
		return Outcome.failure(
			ErrorCodes.REFORGE_TRANSFER_SAME_PIECE, "Quelle und Ziel sind dasselbe Stück."
		)
	var source_check := check_affix_step(holdings, gear, source_id, content)
	if not source_check.is_ok:
		return Outcome.failure(source_check.code, "Quelle: %s" % source_check.message)
	if (
		ItemReforge.get_slot(holdings, source_id, content)
		!= ItemReforge.get_slot(holdings, target_id, content)
	):
		return Outcome.failure(
			ErrorCodes.REFORGE_TRANSFER_WRONG_TYPE,
			"Übertragen geht nur zwischen Stücken derselben Item-Art."
		)
	if not relics.get_sockets(source_id).is_empty():
		return Outcome.failure(
			ErrorCodes.REFORGE_TRANSFER_SOURCE_HAS_RELICS,
			"In der Quelle steckt ein geprägtes Relikt; nimm es vorher heraus."
		)
	var source := gear.get_affixes(source_id)
	var target := gear.get_affixes(target_id)
	for place_check: Outcome in [
		_check_place(source, source_index), _check_place(target, target_index)
	]:
		if not place_check.is_ok:
			return place_check
	var moved := source.affixes[source_index]
	var affix_check := _check_affix_fits(target, target_index, moved.affix_id, content)
	if not affix_check.is_ok:
		return affix_check
	return ItemReforge.check_cost(
		holdings, get_resource_cost(content.reforge_config.transfer_item_id, content), content
	)


## Der Affix auf `source_index` der Quelle, wie er auf dem Ziel ankäme: Tier und Wurf bleiben, das
## Tier höchstens so gut wie die Herkunfts-Grenze des Ziels (T1 auf einem Krypta-Stück wird T4).
## Ein Stückzahl-Affix bleibt ohne Tier. Für die Anzeige vor dem Übertragen.
static func get_transferred_affix(
	gear: GearAffixStore,
	target_id: String,
	source_id: String,
	source_index: int,
	content: GameContent
) -> RolledAffix:
	var moved := gear.get_affixes(source_id).affixes[source_index]
	if moved.tier == RolledAffix.NO_TIER:
		return moved
	var cap := ItemReforge.get_origin_cap(gear.get_affixes(target_id), content)
	return RolledAffix.create(moved.affix_id, maxi(moved.tier, cap), moved.roll_t)


## Übertragen (PRD 4.1): Der Affix ersetzt den auf `target_index` des Ziels
## (`get_transferred_affix`); die Quelle zerfällt ganz, ohne Essenz und ohne Barren
## (`ReforgePlan.removed_instance_id`). Fehlschlag wie `check_transfer`.
static func plan_transfer(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	relics: RelicHoldings,
	target_id: String,
	source_id: String,
	source_index: int,
	target_index: int,
	content: GameContent
) -> Outcome:
	var check := check_transfer(
		holdings, gear, relics, target_id, source_id, source_index, target_index, content
	)
	if not check.is_ok:
		return check
	var target := gear.get_affixes(target_id)
	var affixes: Array[RolledAffix] = target.affixes.duplicate()
	affixes[target_index] = get_transferred_affix(gear, target_id, source_id, source_index, content)
	var cost := get_resource_cost(content.reforge_config.transfer_item_id, content)
	var plan := ReforgePlan.create(
		target_id,
		ItemReforge.pay(holdings, cost, content).without_instance(source_id),
		target,
		target.with_values(target.base_value, affixes)
	)
	plan.removed_instance_id = source_id
	return plan


## Ob sich für den Affix-Platz `place_index` die Auswahl zeigen lässt. Fehlschlag, in dieser
## Reihenfolge: wie `check_affix_step`, REFORGE_INVALID_PLACE, REFORGE_CHOICE_NO_OPTIONS (kein
## anderer Affix im Pool), REFORGE_NO_MATERIAL (keine Verbotene Seite).
static func check_choice(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	place_index: int,
	content: GameContent
) -> Outcome:
	var step_check := check_affix_step(holdings, gear, instance_id, content)
	if not step_check.is_ok:
		return step_check
	var piece := gear.get_affixes(instance_id)
	var place_check := _check_place(piece, place_index)
	if not place_check.is_ok:
		return place_check
	var probe := RandomNumberGenerator.new()
	if _roll_choice_options(holdings, piece, instance_id, place_index, content, probe).is_empty():
		return Outcome.failure(
			ErrorCodes.REFORGE_CHOICE_NO_OPTIONS, "Für diesen Platz gibt es keinen anderen Affix."
		)
	return ItemReforge.check_cost(
		holdings, get_resource_cost(content.reforge_config.choice_item_id, content), content
	)


## Auswählen, erster Teil (PRD 4.1): würfelt bis zu `choice_option_count` verschiedene Affixe aus
## dem Pool der Item-Art, keiner, den das Stück schon trägt (auch nicht der alte), Stückzahl-Affixe
## nur, wenn die Herkunft sie fallen lässt. Jeder hat das Tier des alten Affixes und schon seinen
## Wurf; war der alte ein Stückzahl-Affix ohne Tier, würfelt das Tier im Fenster des dritten Affixes
## (`ItemCorruption.get_third_affix_window`). Erfolg ist eine `AffixChoiceOffer` mit dem Besitz ohne
## die Verbotene Seite; Fehlschlag wie `check_choice`.
static func plan_choice_offer(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	place_index: int,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_choice(holdings, gear, instance_id, place_index, content)
	if not check.is_ok:
		return check
	var piece := gear.get_affixes(instance_id)
	var options := _roll_choice_options(holdings, piece, instance_id, place_index, content, rng)
	var cost := get_resource_cost(content.reforge_config.choice_item_id, content)
	return AffixChoiceOffer.create(
		instance_id, place_index, piece, options, ItemReforge.pay(holdings, cost, content)
	)


## Auswählen, zweiter Teil: Die Option `option_index` ersetzt den Affix auf dem Platz der Auswahl;
## kostet nichts mehr. Fehlschlag: REFORGE_CHOICE_EXPIRED (das Stück ist weg oder hat sich seit dem
## Zeigen geändert), REFORGE_INVALID_PLACE (keine solche Option).
static func plan_choice_pick(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	offer: AffixChoiceOffer,
	option_index: int,
	content: GameContent
) -> Outcome:
	var piece := gear.get_affixes(offer.instance_id)
	var owned := ItemReforge.check_piece(holdings, gear, offer.instance_id, content)
	if not owned.is_ok or piece.to_dict() != offer.piece_before.to_dict():
		return Outcome.failure(
			ErrorCodes.REFORGE_CHOICE_EXPIRED,
			"Die Auswahl gilt nicht mehr; das Stück hat sich geändert."
		)
	if option_index < 0 or option_index >= offer.options.size():
		return Outcome.failure(ErrorCodes.REFORGE_INVALID_PLACE, "Diese Option gibt es nicht.")
	var affixes: Array[RolledAffix] = piece.affixes.duplicate()
	affixes[offer.place_index] = offer.options[option_index]
	return ReforgePlan.create(
		offer.instance_id, holdings, piece, piece.with_values(piece.base_value, affixes)
	)


## Die Optionen der Auswahl (siehe `plan_choice_offer`); leer ohne passenden Affix im Pool.
static func _roll_choice_options(
	holdings: ItemHoldings,
	piece: ItemAffixes,
	instance_id: String,
	place_index: int,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Array[RolledAffix]:
	var taken: Array[StringName] = []
	for rolled in piece.get_all():
		taken.append(rolled.affix_id)
	var old_tier := piece.affixes[place_index].tier
	var window := ItemCorruption.get_third_affix_window(piece, content)
	if old_tier != RolledAffix.NO_TIER:
		window = GearTierWindowDef.new()
		window.best_tier = old_tier
		window.worst_tier = old_tier
	var source := GearOrigin.find_source(piece.origin_id, content)
	return GearRoll.roll_affix_places(
		content.gear_affixes.get_pool(ItemReforge.get_slot(holdings, instance_id, content)),
		taken,
		source.get_count_affix_ids(),
		window,
		content.reforge_config.better_tier_weight_factor,
		1,
		content.reforge_config.choice_option_count,
		content.gear_affixes,
		rng
	)


## Erfolg, wenn `affix_id` auf den Platz `target_index` des Ziels darf (siehe `check_transfer`).
static func _check_affix_fits(
	target: ItemAffixes, target_index: int, affix_id: StringName, content: GameContent
) -> Outcome:
	var taken: Array[StringName] = [target.base_value.affix_id]
	for index in target.affixes.size():
		if index != target_index:
			taken.append(target.affixes[index].affix_id)
	if taken.has(affix_id):
		return Outcome.failure(
			ErrorCodes.REFORGE_TRANSFER_AFFIX_TAKEN, "Das Ziel trägt diesen Affix schon."
		)
	if content.gear_affixes.get_affix(affix_id) is CountGearAffixDef:
		var source := GearOrigin.find_source(target.origin_id, content)
		if not source.get_count_affix_ids().has(affix_id):
			return Outcome.failure(
				ErrorCodes.REFORGE_TRANSFER_COUNT_NOT_ALLOWED,
				"Die Herkunft des Ziels lässt diesen Stückzahl-Affix nicht fallen."
			)
	return Outcome.success()


## Erfolg, wenn das Stück an `index` einen Affix trägt (der Grundwert zählt nicht), sonst
## REFORGE_INVALID_PLACE.
static func _check_place(piece: ItemAffixes, index: int) -> Outcome:
	if index < 0 or index >= piece.affixes.size():
		return Outcome.failure(
			ErrorCodes.REFORGE_INVALID_PLACE, "An dieser Stelle trägt das Stück keinen Affix."
		)
	return Outcome.success()


## Derselbe Affix im selben Tier mit neuem Wurf; ein Stückzahl-Affix ohne Tier bleibt.
static func _reroll_value(rolled: RolledAffix, rng: RandomNumberGenerator) -> RolledAffix:
	if rolled.tier == RolledAffix.NO_TIER:
		return rolled
	return RolledAffix.create(rolled.affix_id, rolled.tier, rng.randf())
