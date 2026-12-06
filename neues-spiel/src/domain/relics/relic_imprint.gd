class_name RelicImprint
extends RefCounted
## Prägen beim Juwelier (PRD_Sockel_Praegen 6). Entscheidung und Aktion getrennt (Regel 5):
##   - Prägen: ein Relikt aus dem Lager in freie Sockel eines Items (oder an die Stelle eines
##     geprägten, das dabei zerstört wird: Überprägen); kostet Barren, gibt Juwelier-XP, das Relikt
##     verschwindet aus dem Lager.
##   - Umprägen: ein geprägtes Relikt mit unverändertem Wurf auf ein anderes Item mit genug freien
##     Sockeln; kostet Barren, keine XP.
##   - Leeren: ein geprägtes Relikt zerstören, kostenlos.
## Ziel kann auch eine vergebene Fassung des Passivbaums sein (`TreeSockets`, nur 1×1-Relikte; die
## große Fassung nimmt ein Relikt bis 1×2).
## Rein; `GameState` führt aus und speichert. `is_free` (Dev-Schalter) lässt die Kosten weg.


## Plant das Prägen von `relic_instance_id` (im Lager) auf `item_instance_id`; mit
## `replaced_index` ab 0 an die Stelle dieses geprägten Relikts. Erfolg ist ein `RelicImprintPlan`.
static func plan_imprint(
	save_data: SaveData,
	item_instance_id: String,
	relic_instance_id: String,
	replaced_index: int,
	is_free: bool,
	game_content: GameContent
) -> Outcome:
	var config := game_content.relic_imprint
	var level := save_data.skills.get_progress(Skills.SkillType.JEWELCRAFTING).level
	if level < config.min_level:
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_LOCKED, "Prägen ab Juwelier-Level %d." % config.min_level
		)
	var sockets := _sockets_of(save_data, item_instance_id, game_content)
	if sockets == null or sockets.count == 0:
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_UNKNOWN_ITEM, "Dieses Item hat keine Sockel."
		)
	var relic_entry := save_data.holdings.find_entry(relic_instance_id)
	var relics := save_data.meta_progression.relics
	if relic_entry == null or not relics.relic_rolls.has(relic_instance_id):
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_UNKNOWN_RELIC, "Dieses Relikt gibt es nicht."
		)
	var relic := game_content.relics.get_relic(relic_entry.item_id)
	var tree_check := TreeSockets.check_target(
		item_instance_id,
		save_data.meta_progression.passive_node_ids,
		relic.socket_cost(),
		game_content.passive_tree
	)
	if not tree_check.is_ok:
		return tree_check
	if replaced_index >= sockets.minted.size():
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_UNKNOWN_SOCKET, "Diesen Sockel gibt es nicht."
		)
	var free := sockets.get_free()
	if replaced_index >= 0:
		free = sockets.count - sockets.get_used() + sockets.costs[replaced_index]
	if free < relic.socket_cost():
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_NO_SOCKET,
			"Das Relikt braucht %d freie Sockel." % relic.socket_cost()
		)
	var cost: Array[RecipeInput] = []
	if not is_free:
		cost = config.get_imprint_cost(relic.tier)
	if not Eligibility.has_enough_inputs(cost, save_data.holdings.get_quantities()):
		return Outcome.failure(ErrorCodes.RELIC_IMPRINT_MISSING_MATERIALS, "Nicht genug Material")
	return RelicImprintPlan.create(
		item_instance_id,
		MintedRelic.create(relic.id, relics.relic_rolls[relic_instance_id]),
		relic_instance_id,
		replaced_index,
		cost,
		config.get_imprint_xp(relic.tier)
	)


## Plant das Umprägen des geprägten Relikts `minted_index` von `source_instance_id` auf
## `target_instance_id`. Erfolg ist ein `RelicImprintPlan` (ohne XP).
static func plan_remint(
	save_data: SaveData,
	source_instance_id: String,
	minted_index: int,
	target_instance_id: String,
	is_free: bool,
	game_content: GameContent
) -> Outcome:
	var source := _sockets_of(save_data, source_instance_id, game_content)
	if source == null or minted_index < 0 or minted_index >= source.minted.size():
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_UNKNOWN_SOCKET, "Diesen Sockel gibt es nicht."
		)
	var target := _sockets_of(save_data, target_instance_id, game_content)
	if target == null or target_instance_id == source_instance_id:
		return Outcome.failure(ErrorCodes.RELIC_IMPRINT_UNKNOWN_ITEM, "Wähle ein anderes Item.")
	var minted := source.minted[minted_index]
	var tree_check := TreeSockets.check_target(
		target_instance_id,
		save_data.meta_progression.passive_node_ids,
		source.costs[minted_index],
		game_content.passive_tree
	)
	if not tree_check.is_ok:
		return tree_check
	if target.get_free() < source.costs[minted_index]:
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_NO_SOCKET,
			"Das Ziel braucht %d freie Sockel." % source.costs[minted_index]
		)
	var relic := game_content.relics.get_relic(minted.relic_id)
	var cost: Array[RecipeInput] = []
	if not is_free and relic != null:
		cost = game_content.relic_imprint.get_remint_cost(relic.tier)
	if not Eligibility.has_enough_inputs(cost, save_data.holdings.get_quantities()):
		return Outcome.failure(ErrorCodes.RELIC_IMPRINT_MISSING_MATERIALS, "Nicht genug Material")
	var plan := RelicImprintPlan.create(target_instance_id, minted, "", -1, cost, 0)
	plan.source_instance_id = source_instance_id
	plan.source_index = minted_index
	return plan


## Führt einen Plan aus (Prägen oder Umprägen): Kosten ab, Relikt aus dem Lager oder vom alten Item,
## an das Ziel-Item, Juwelier-XP dazu (mit Level-up-Ereignis).
static func apply(
	save_data: SaveData, plan: RelicImprintPlan, game_content: GameContent
) -> RelicImprintResult:
	var holdings := save_data.holdings.with_inputs_taken(plan.cost, game_content)
	var relics := save_data.meta_progression.relics
	if not plan.relic_instance_id.is_empty():
		holdings = holdings.without_instance(plan.relic_instance_id)
		relics = relics.without_relic(plan.relic_instance_id)
	if not plan.source_instance_id.is_empty():
		var source_sockets := relics.get_sockets(plan.source_instance_id)
		source_sockets.remove_at(plan.source_index)
		relics = relics.with_sockets(plan.source_instance_id, source_sockets)
	var target_sockets := relics.get_sockets(plan.item_instance_id)
	if plan.replaced_index >= 0:
		target_sockets[plan.replaced_index] = plan.minted
	else:
		target_sockets.append(plan.minted)
	relics = relics.with_sockets(plan.item_instance_id, target_sockets)
	var progress := save_data.skills.get_progress(Skills.SkillType.JEWELCRAFTING)
	var xp_application := game_content.get_level_curve(Skills.SkillType.JEWELCRAFTING).apply_xp(
		progress.xp, progress.level, plan.xp
	)
	var events: Array[GameEvent] = []
	if xp_application.leveled_up:
		events.append(
			GameEvent.level_up(
				Skills.SkillType.JEWELCRAFTING, xp_application.new_level, [] as Array[String]
			)
		)
	var skills := save_data.skills.with_progress(
		Skills.SkillType.JEWELCRAFTING,
		SkillProgress.create(xp_application.new_level, xp_application.new_xp)
	)
	return RelicImprintResult.create(
		save_data.with_holdings(holdings).with_skills(skills).with_meta_progression(
			save_data.meta_progression.with_relics(relics)
		),
		events
	)


## Leert den Sockel `minted_index` dieses Items: Das Relikt ist zerstört (kostenlos). Erfolg ist ein
## `RelicImprintResult`; Fehlschlag RELIC_IMPRINT_UNKNOWN_SOCKET.
static func clear_socket(
	save_data: SaveData, item_instance_id: String, minted_index: int
) -> Outcome:
	var relics := save_data.meta_progression.relics
	var sockets := relics.get_sockets(item_instance_id)
	if minted_index < 0 or minted_index >= sockets.size():
		return Outcome.failure(
			ErrorCodes.RELIC_IMPRINT_UNKNOWN_SOCKET, "Diesen Sockel gibt es nicht."
		)
	sockets.remove_at(minted_index)
	return RelicImprintResult.create(
		save_data.with_meta_progression(
			save_data.meta_progression.with_relics(relics.with_sockets(item_instance_id, sockets))
		),
		[] as Array[GameEvent]
	)


## Die Sockel einer Instanz in irgendeinem Container oder einer Fassung des Passivbaums
## (`TreeSockets`), oder `null`, wenn es sie nicht gibt.
static func _sockets_of(
	save_data: SaveData, instance_id: String, game_content: GameContent
) -> ItemSockets:
	if TreeSockets.is_holder(instance_id):
		return TreeSockets.sockets_of(instance_id, save_data.meta_progression.relics, game_content)
	var grid_entry := save_data.holdings.find_entry(instance_id)
	if grid_entry == null:
		return null
	return ItemSockets.of(
		instance_id,
		game_content.get_item(grid_entry.item_id),
		ItemQuality.get_tier(save_data.item_qualities, instance_id),
		save_data.meta_progression.relics,
		game_content,
		save_data.meta_progression.get_extra_sockets(instance_id),
		save_data.meta_progression.gear
	)
