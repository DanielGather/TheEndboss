class_name ItemReforge
extends RefCounted
## Die Werkbank der Schmiede (PRD Item-Umschmieden 4, 5): Neu würfeln der Affixe eines Rüstungs-
## oder Schmuckstücks. Reine Entscheidung (Regel 5): Inhalt und Zufall kommen als Parameter,
## `check_*` würfelt nie, `plan_*` würfelt und liefert einen `ReforgePlan`, `apply` übernimmt ihn in
## den Spielstand. Umschmiedbar ist nur, was gewürfelte Werte (`ItemAffixes`) trägt: Stäbe, Rahmen
## und alles andere nicht.


## Was ein Wurf mit dieser Essenz auf diesem Stück kostet: eine Essenz und die Barren seiner
## Herkunft (Item-ID → Menge). Leer, wenn das Stück nicht umschmiedbar ist.
static func get_reroll_cost(
	gear: GearAffixStore, instance_id: String, essence_item_id: String, content: GameContent
) -> Dictionary[String, int]:
	var cost: Dictionary[String, int] = {}
	var piece := gear.get_affixes(instance_id)
	if piece == null or content.reforge_config == null:
		return cost
	var ingot_id := content.reforge_config.get_ingot_item_id(piece.origin_id)
	if ingot_id.is_empty():
		return cost
	cost[essence_item_id] = 1
	cost[ingot_id] = cost.get(ingot_id, 0) + content.reforge_config.reroll_ingot_count
	return cost


## Die Herkunfts-Grenze dieses Stücks: das beste Tier, das seine Herkunft geben kann (Krypta 4,
## Warlock 3, Friedhof und Deathknight 1). 0 ohne bekannte Herkunft.
static func get_origin_cap(piece: ItemAffixes, content: GameContent) -> int:
	var source := GearOrigin.find_source(piece.origin_id, content)
	return source.get_best_tier() if source != null else 0


## Das Fenster, in dem die Affixe mit dieser Essenz landen: das der Essenz, beide Enden höchstens so
## gut wie die Herkunfts-Grenze. Eine Glorreiche Essenz (T2–T1) auf einem Krypta-Stück ergibt T4.
static func get_effective_window(essence: EssenceDef, origin_cap: int) -> GearTierWindowDef:
	var window := essence.get_tier_window()
	window.best_tier = maxi(window.best_tier, origin_cap)
	window.worst_tier = maxi(window.worst_tier, origin_cap)
	return window


## Alle Essenzen, von klein nach groß, mit dem Fenster, das sie auf diesem Stück hätten, und dem
## Vorrat. Leer, wenn das Stück nicht umschmiedbar ist.
static func list_essence_options(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Array[ReforgeEssenceOption]:
	var options: Array[ReforgeEssenceOption] = []
	if not check_piece(holdings, gear, instance_id, content).is_ok:
		return options
	var cap := get_origin_cap(gear.get_affixes(instance_id), content)
	for essence in content.essence_config.essences:
		options.append(
			ReforgeEssenceOption.create(
				essence.item_id,
				essence.get_tier_window(),
				get_effective_window(essence, cap),
				holdings.count_of(essence.item_id)
			)
		)
	return options


## Ob sich dieses Stück mit dieser Essenz neu würfeln lässt, ohne zu würfeln. Fehlschlag, in dieser
## Reihenfolge: REFORGE_NOT_REFORGEABLE (nicht im Besitz, keine gewürfelten Werte – Stab, Rahmen –
## oder eine Herkunft ohne Quelle oder Barren), REFORGE_ITEM_CORRUPTED, REFORGE_ITEM_UNIQUE (ein
## Unikat), REFORGE_NO_ESSENCE (keine
## Essenz oder keine im Besitz), REFORGE_NO_MATERIAL (zu wenig Barren).
static func check_reroll(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	essence_item_id: String,
	content: GameContent
) -> Outcome:
	var piece_check := check_piece(holdings, gear, instance_id, content)
	if not piece_check.is_ok:
		return piece_check
	var corrupted := _check_not_corrupted(gear, instance_id)
	if not corrupted.is_ok:
		return corrupted
	var unique := check_not_unique(holdings, instance_id, content)
	if not unique.is_ok:
		return unique
	var essence := content.essence_config.get_essence(essence_item_id)
	if essence == null or holdings.count_of(essence_item_id) < 1:
		return Outcome.failure(
			ErrorCodes.REFORGE_NO_ESSENCE, "Zum Neu würfeln fehlt eine Essenz dieser Stufe."
		)
	var cost := get_reroll_cost(gear, instance_id, essence_item_id, content)
	return check_cost(holdings, cost, content)


## Würfelt beide Affixe dieses Stücks neu (PRD 4.1, 4.2): jeder mit seinem Tier im Fenster der
## Essenz, gesetzt auf die Herkunfts-Grenze, wenn er besser wäre. Grundwert, Sockel und Herkunft
## bleiben, Qualität und Effekt liegen woanders und bleiben ebenso. Stückzahl-Affixe nur, wenn die
## Herkunft sie fallen lässt und die Essenz sie erlaubt (`EssenceDef.count_affix_ids`). Erfolg ist
## ein `ReforgePlan`; Fehlschlag wie `check_reroll` (dann wird nicht gewürfelt).
static func plan_reroll(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	essence_item_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_reroll(holdings, gear, instance_id, essence_item_id, content)
	if not check.is_ok:
		return check
	var piece := gear.get_affixes(instance_id)
	var essence := content.essence_config.get_essence(essence_item_id)
	var source := GearOrigin.find_source(piece.origin_id, content)
	var allowed_count_ids: Array[StringName] = []
	for affix_id in source.get_count_affix_ids():
		if essence.count_affix_ids.has(affix_id):
			allowed_count_ids.append(affix_id)
	var new_affixes := GearRoll.roll_affixes(
		content.gear_affixes.get_pool(get_slot(holdings, instance_id, content)),
		piece.base_value.affix_id,
		allowed_count_ids,
		essence.get_tier_window(),
		content.reforge_config.better_tier_weight_factor,
		source.get_best_tier(),
		content.gear_affixes,
		rng
	)
	var rerolled := piece.with_values(piece.base_value, new_affixes)
	var cost := get_reroll_cost(gear, instance_id, essence_item_id, content)
	return ReforgePlan.create(instance_id, pay(holdings, cost, content), piece, rerolled)


## Was der nächste Sockel dieses Stücks kostet (PRD 5.1: der erste 1, der zweite 2, der dritte 4,
## der vierte 8 Geisteressenzen). Leer, wenn das Stück keinen weiteren Sockel bekommen kann.
static func get_socket_cost(
	gear: GearAffixStore, instance_id: String, content: GameContent
) -> Dictionary[String, int]:
	var cost: Dictionary[String, int] = {}
	var piece := gear.get_affixes(instance_id)
	var config := content.reforge_config
	if piece == null or config == null:
		return cost
	if piece.socket_count >= mini(content.socket_config.max_sockets, config.socket_costs.size()):
		return cost
	cost[config.socket_item_id] = config.socket_costs[piece.socket_count]
	return cost


## Ob dieses Stück einen weiteren Sockel bekommen kann. Fehlschlag, in dieser Reihenfolge:
## REFORGE_NOT_REFORGEABLE (keine gewürfelten Werte oder nicht im Besitz),
## REFORGE_NO_SOCKETS_ON_TYPE (Item-Art ohne Sockel), REFORGE_MAX_SOCKETS (schon so viele wie
## `SocketConfig.max_sockets`), REFORGE_NO_MATERIAL (zu wenig Geisteressenz).
static func check_add_socket(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var owned := _check_owned(holdings, gear, instance_id, content)
	if not owned.is_ok:
		return owned
	var slot := get_slot(holdings, instance_id, content)
	if not content.socket_config.socket_slots.has(slot):
		return Outcome.failure(
			ErrorCodes.REFORGE_NO_SOCKETS_ON_TYPE, "Diese Item-Art trägt keine Sockel."
		)
	var cost := get_socket_cost(gear, instance_id, content)
	if cost.is_empty():
		return Outcome.failure(
			ErrorCodes.REFORGE_MAX_SOCKETS,
			"Das Stück hat schon %d Sockel, mehr geht nicht." % content.socket_config.max_sockets
		)
	return check_cost(holdings, cost, content)


## Gibt dem Stück einen weiteren Sockel (PRD 5.1). Geprägte Relikte bleiben, wo sie sind (sie liegen
## je Instanz in `RelicHoldings`). Erfolg ist ein `ReforgePlan`; Fehlschlag wie `check_add_socket`.
static func plan_add_socket(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var check := check_add_socket(holdings, gear, instance_id, content)
	if not check.is_ok:
		return check
	var piece := gear.get_affixes(instance_id)
	var socketed := piece.with_socket_count(piece.socket_count + 1)
	var cost := get_socket_cost(gear, instance_id, content)
	return ReforgePlan.create(instance_id, pay(holdings, cost, content), piece, socketed)


## Was ein Qualitäts-Wurf kostet (PRD 5.2: 3 Knochenstaub). Leer ohne `ReforgeConfig`.
static func get_quality_cost(content: GameContent) -> Dictionary[String, int]:
	var cost: Dictionary[String, int] = {}
	if content.reforge_config != null:
		cost[content.reforge_config.quality_item_id] = content.reforge_config.quality_cost
	return cost


## Ob sich die Qualität dieses Stücks neu würfeln lässt. Fehlschlag: REFORGE_NOT_REFORGEABLE (keine
## gewürfelten Werte oder nicht im Besitz), REFORGE_ITEM_CORRUPTED oder REFORGE_NO_MATERIAL (zu
## wenig Knochenstaub).
static func check_reroll_quality(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var owned := _check_owned(holdings, gear, instance_id, content)
	if not owned.is_ok:
		return owned
	var corrupted := _check_not_corrupted(gear, instance_id)
	if not corrupted.is_ok:
		return corrupted
	return check_cost(holdings, get_quality_cost(content), content)


## Würfelt die Qualität neu (PRD 5.2), mit den Chancen des Funds (`GearFind.roll_quality`); sie kann
## schlechter werden. Wird das Stück zum Kunstwerk, zieht es einen Effekt aus dem Pool seiner Art;
## bleibt es Kunstwerk, behält es seinen Effekt; verliert es die Stufe, verliert es den Effekt.
## Erfolg ist ein `ReforgePlan` mit `changes_quality`; Fehlschlag wie `check_reroll_quality`.
static func plan_reroll_quality(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	item_qualities: Dictionary[String, int],
	item_artwork_effects: Dictionary[String, String],
	instance_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_reroll_quality(holdings, gear, instance_id, content)
	if not check.is_ok:
		return check
	var old_quality := ItemQuality.get_tier(item_qualities, instance_id)
	var old_effect: String = item_artwork_effects.get(instance_id, "")
	var new_quality := GearFind.roll_quality(content.quality_config, rng)
	var new_effect := ""
	if new_quality == ItemQuality.Tier.ARTWORK:
		new_effect = old_effect
		if old_quality != ItemQuality.Tier.ARTWORK or old_effect.is_empty():
			var equipment := content.get_item(holdings.find_entry(instance_id).item_id)
			new_effect = GearFind.roll_artwork_effect(
				equipment as GridEquipmentItemDef, new_quality, content, rng
			)
	return ReforgePlan.create_quality(
		instance_id,
		pay(holdings, get_quality_cost(content), content),
		gear.get_affixes(instance_id),
		old_quality,
		new_quality,
		old_effect,
		new_effect
	)


## Verlangt die Werkbank vor dem Qualitäts-Wurf eine Bestätigung? Ab `quality_confirm_from` (PRD
## 5.2: Meisterwerk), weil die neue Qualität schlechter sein kann.
static func needs_quality_confirmation(quality: ItemQuality.Tier, content: GameContent) -> bool:
	var config := content.reforge_config
	return config != null and quality >= config.quality_confirm_from


## Übernimmt einen Plan in den Spielstand: Besitz, die Werte des Stücks und, beim Qualitäts-Wurf,
## Qualität und Kunstwerk-Effekt. Ein zerfallenes Stück (Übertragen, `removed_instance_id`) verliert
## Werte, Qualität und Effekt; aus dem Besitz nimmt es schon der Plan. Der übergebene Stand bleibt
## unverändert.
static func apply(save_data: SaveData, plan: ReforgePlan) -> SaveData:
	var gear := save_data.meta_progression.gear.with_piece(plan.instance_id, plan.affixes_after)
	var meta := save_data.meta_progression.with_gear(gear)
	var removed_id := plan.removed_instance_id
	if not removed_id.is_empty():
		meta = meta.without_item_data_of([removed_id] as Array[String])
	var updated := save_data.with_holdings(plan.holdings_after).with_meta_progression(meta)
	if not removed_id.is_empty():
		updated = updated.without_quality_of(removed_id)
	if not plan.changes_quality:
		return updated
	var qualities: Dictionary[String, int] = updated.item_qualities.duplicate()
	var effects: Dictionary[String, String] = updated.item_artwork_effects.duplicate()
	qualities.erase(plan.instance_id)
	effects.erase(plan.instance_id)
	if plan.quality_after != ItemQuality.Tier.NORMAL:
		qualities[plan.instance_id] = plan.quality_after
	if not plan.artwork_effect_after.is_empty():
		effects[plan.instance_id] = plan.artwork_effect_after
	return updated.with_quality_data(qualities, effects)


## Erfolg, wenn das Stück im Besitz ist und gewürfelte Werte trägt (Rüstung, Schmuck); sonst
## REFORGE_NOT_REFORGEABLE.
static func _check_owned(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var piece := gear.get_affixes(instance_id)
	if piece == null or holdings.find_entry(instance_id) == null or content.reforge_config == null:
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE,
			"Umschmieden lässt sich nur Rüstung und Schmuck mit Affixen."
		)
	if get_slot(holdings, instance_id, content) == GridEquipmentItemDef.EquipmentSlot.UNSET:
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE, 'Das Item "%s" ist keine Ausrüstung.' % instance_id
		)
	return Outcome.success()


## Erfolg, wenn das Stück im Besitz ist, gewürfelte Werte trägt (Rüstung, Schmuck) und seine
## Herkunft eine Quelle und Barren hat (Neu würfeln, Verderben); sonst REFORGE_NOT_REFORGEABLE. Ob
## es verderbt ist, prüft jeder Schritt selbst.
static func check_piece(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var owned := _check_owned(holdings, gear, instance_id, content)
	if not owned.is_ok:
		return owned
	var piece := gear.get_affixes(instance_id)
	var has_source := GearOrigin.find_source(piece.origin_id, content) != null
	if not has_source or content.reforge_config.get_ingot_item_id(piece.origin_id).is_empty():
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE,
			(
				'Die Herkunft "%s" ist unbekannt; das Stück lässt sich nicht umschmieden.'
				% piece.origin_id
			)
		)
	return Outcome.success()


## Erfolg, wenn das Stück nicht verderbt ist, sonst REFORGE_ITEM_CORRUPTED (PRD 6.1: Sockel gehen
## weiter, Neu würfeln und Qualität nicht).
static func _check_not_corrupted(gear: GearAffixStore, instance_id: String) -> Outcome:
	if gear.get_affixes(instance_id).is_corrupted:
		return Outcome.failure(
			ErrorCodes.REFORGE_ITEM_CORRUPTED,
			"Das Stück ist verderbt und lässt sich nicht mehr umschmieden."
		)
	return Outcome.success()


## Erfolg, wenn das Stück kein Unikat ist, sonst REFORGE_ITEM_UNIQUE (PRD Boss-Ressourcen und
## Unikate 5.1: kein Neu würfeln, kein Verderben, kein Schritt mit Boss-Ressourcen; Sockel und
## Qualität gehen).
static func check_not_unique(
	holdings: ItemHoldings, instance_id: String, content: GameContent
) -> Outcome:
	var grid_entry := holdings.find_entry(instance_id)
	var equipment := (
		content.get_item(grid_entry.item_id) as GridEquipmentItemDef if grid_entry != null else null
	)
	if equipment == null or not equipment.is_unique():
		return Outcome.success()
	return Outcome.failure(
		ErrorCodes.REFORGE_ITEM_UNIQUE,
		"Ein Unikat hat einen festen Effekt; seine Werte lassen sich nicht umschmieden."
	)


## Erfolg, wenn alles aus `cost` im Besitz ist, sonst REFORGE_NO_MATERIAL mit dem, was fehlt (die
## Differenz zum Vorrat, nicht die ganzen Kosten).
static func check_cost(
	holdings: ItemHoldings, cost: Dictionary[String, int], content: GameContent
) -> Outcome:
	for item_id in cost:
		var missing := cost[item_id] - holdings.count_of(item_id)
		if missing > 0:
			return Outcome.failure(
				ErrorCodes.REFORGE_NO_MATERIAL,
				"Es fehlt: %d × %s." % [missing, content.get_display_name(item_id)]
			)
	return Outcome.success()


## Der Besitz, nachdem `cost` bezahlt ist (vorher mit `check_cost` prüfen).
static func pay(
	holdings: ItemHoldings, cost: Dictionary[String, int], content: GameContent
) -> ItemHoldings:
	var paid := holdings
	for item_id in cost:
		paid = paid.with_taken(item_id, cost[item_id], content)
	return paid


## Die Item-Art des Stücks mit dieser Instanz-ID, `UNSET`, wenn es keine Ausrüstung im Besitz ist.
static func get_slot(
	holdings: ItemHoldings, instance_id: String, content: GameContent
) -> GridEquipmentItemDef.EquipmentSlot:
	var grid_entry := holdings.find_entry(instance_id)
	var equipment := (
		content.get_item(grid_entry.item_id) as GridEquipmentItemDef if grid_entry != null else null
	)
	if equipment == null:
		return GridEquipmentItemDef.EquipmentSlot.UNSET
	return equipment.equipment_slot
