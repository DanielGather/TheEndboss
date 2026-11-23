class_name ForgeCraft
extends RefCounted
## Die Schmiede als Station (PRD Inventar 5.3). Sie hat die Fächer Barren (Eingabe) und Fertig
## (Ausgabe); der Zusatz (Knochen, Geisteressenz, eine Essenz) kommt aus Taschen und Lager (PRD
## Essenzen 4). Reine Schritte im Muster `plan_*` (Regel 5),
## kein I/O, keine Zeit, der Zufall kommt als Parameter; Zustand und Speichern gehören `GameState`:
##   1. `plan_fill_ingots`  - alle Barren aus Lager und Taschen in die Eingabe legen
##   2. `forge`             - ein Rezept schmieden: Barren aus der Eingabe, ein Zusatz aus Taschen
##                            und Lager, das Stück mit gewürfelter Qualität (und bei einer Essenz
##                            Veredelung und Extra-Sockeln) in die Ausgabe, XP gutschreiben
##   3. `plan_empty_output` - das Fertige ins Lager räumen
## Rezepte (Barren, Level, XP) stehen in den Schmiede-Rezepten, die Chancen je Zusatz in der
## `ForgeConfig`. Anders als beim Juwelier gibt es weder Level-Abstand noch Mitleid: Allein der
## gewählte Zusatz bestimmt die Chancen. Rüstung bekommt nur den Wertebonus der Stufe.


## Die Chance jeder Stufe außer Normal bei diesem Zusatz (leere ID = keiner); leer, wenn weder
## die `ForgeConfig` noch die `EssenceConfig` den Zusatz kennt. Eine Essenz hat die Chancen
## "kein Zusatz" plus ihre Boni (PRD Essenzen 5).
static func get_chances(
	forge_config: ForgeConfig, additive_item_id: String, essence_config: EssenceConfig = null
) -> Dictionary[ItemQuality.Tier, float]:
	var additive := forge_config.get_additive(additive_item_id)
	if additive != null:
		return additive.get_chances()
	var essence := _find_essence(essence_config, additive_item_id)
	var no_additive := forge_config.get_additive("")
	if essence == null or no_additive == null:
		var no_chances: Dictionary[ItemQuality.Tier, float] = {}
		return no_chances
	var chances := no_additive.get_chances()
	var bonuses := essence.get_quality_bonuses()
	for tier in bonuses:
		chances[tier] += bonuses[tier]
	return chances


## Ist das ein Zusatz, den die Schmiede kennt (aus der `ForgeConfig` oder eine Essenz)?
static func is_additive(game_content: GameContent, additive_item_id: String) -> bool:
	return not (
		get_chances(game_content.forge_config, additive_item_id, game_content.essence_config)
		. is_empty()
	)


## Die Chance jeder Stufe, Normal eingeschlossen (Normal ist der Rest), bei diesem Zusatz. Leer,
## wenn die Config den Zusatz nicht kennt.
static func get_full_chances(
	forge_config: ForgeConfig, additive_item_id: String, essence_config: EssenceConfig = null
) -> Dictionary[ItemQuality.Tier, float]:
	var chances := get_chances(forge_config, additive_item_id, essence_config)
	if chances.is_empty():
		return chances
	var rest := 1.0
	for tier in chances:
		rest -= chances[tier]
	var full_chances: Dictionary[ItemQuality.Tier, float] = {
		ItemQuality.Tier.NORMAL: maxf(rest, 0.0)
	}
	full_chances.merge(chances)
	return full_chances


## Legt alle Barren aus Lager und Taschen in die Eingabe. Fehlschlag: FORGE_UNKNOWN_STATION,
## FORGE_NO_INGOTS (nirgends Barren) oder FORGE_INPUT_FULL. Erfolg ist ein `BulkTransferPlan`.
static func plan_fill_ingots(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	return StationBulk.plan_fill_input(
		holdings,
		bays,
		game_content,
		Outcome.failure(ErrorCodes.FORGE_NO_INGOTS, "Es gibt keine Barren zum Einfüllen."),
		Outcome.failure(ErrorCodes.FORGE_INPUT_FULL, "Das Barren-Fach der Schmiede ist voll.")
	)


## Schmiedet das Rezept einmal. Das Material kommt aus der Eingabe, bei einem gewählten Zusatz
## (`additive_item_id`, leer = keiner) wird ein Stück davon aus Taschen und Lager verbraucht (PRD
## Essenzen 4). Das Stück bekommt die Instanz-ID `crafted-<n>` und eine Qualität nach den Chancen
## des Zusatzes und liegt in der Ausgabe; eine Essenz würfelt danach mit demselben RNG Veredelung
## und Extra-Sockel (`ForgeResult.refinement`). Erfolg ist ein `ForgeResult`. Fehlschlag, in
## dieser Reihenfolge: FORGE_UNKNOWN_STATION, SMITHING_UNKNOWN_RECIPE, SMITHING_LEVEL_TOO_LOW,
## SMITHING_MISSING_MATERIALS (zu wenig Barren in der Eingabe), FORGE_MISSING_ADDITIVE (kein Stück
## des Zusatzes in Taschen und Lager), FORGE_OUTPUT_FULL (kein Platz in der Ausgabe; dann wird
## nichts verbraucht).
static func forge(
	state: CraftingState,
	station_id: String,
	recipe_id: String,
	additive_item_id: String,
	rng: RandomNumberGenerator,
	game_content: GameContent
) -> Outcome:
	var bays := _find_bays(state.holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	var recipe := game_content.get_smithing_recipe(recipe_id)
	if recipe == null:
		return Outcome.failure(
			ErrorCodes.SMITHING_UNKNOWN_RECIPE, "Unbekanntes Rezept: %s" % recipe_id
		)
	if not Eligibility.meets_level_requirement(state.skills.smithing.level, recipe.required_level):
		return Outcome.failure(
			ErrorCodes.SMITHING_LEVEL_TOO_LOW, "Benötigt Schmiede-Level %d" % recipe.required_level
		)

	var holdings := state.holdings
	var input_container := _get_container(holdings, bays.input_id, game_content)
	for recipe_input in recipe.inputs:
		if input_container.count_of(recipe_input.item_id) < recipe_input.quantity:
			return Outcome.failure(
				ErrorCodes.SMITHING_MISSING_MATERIALS, "Nicht genug Barren in der Schmiede"
			)
		input_container = (
			input_container.take(recipe_input.item_id, recipe_input.quantity).container
		)

	if not additive_item_id.is_empty() and holdings.count_of(additive_item_id) < 1:
		return Outcome.failure(ErrorCodes.FORGE_MISSING_ADDITIVE, "Der Zusatz fehlt")

	var instance_id := (
		"%s%d" % [SmithingCraft.INSTANCE_ID_PREFIX, state.account_stats.equipment_crafted_count]
	)
	var id_source := InstanceIdSource.create(
		ItemHoldings.STACK_ID_PREFIX.trim_suffix("-"), holdings.next_stack_number
	)
	var insertion := _get_container(holdings, bays.output_id, game_content).insert_entry(
		GridItemEntry.create(instance_id, recipe.output_item_id, 0, 0, 0), game_content, id_source
	)
	if insertion.leftover_count > 0:
		return Outcome.failure(ErrorCodes.FORGE_OUTPUT_FULL, "Das Fertig-Fach ist voll")

	var holdings_after := (
		holdings
		. with_container_entries(bays.input_id, input_container.entries)
		. with_container_entries(bays.output_id, insertion.container.entries)
	)
	if not additive_item_id.is_empty():
		holdings_after = holdings_after.with_taken(additive_item_id, 1, game_content)
	var crafted := SmithingCraft.apply_smithing_craft(
		state, SmithingCraftPlan.create(recipe, holdings_after), game_content
	)
	var rolled_tier := _roll_tier(game_content, additive_item_id, rng)
	var qualities: Dictionary[String, int] = crafted.state.item_qualities.duplicate()
	if rolled_tier != ItemQuality.Tier.NORMAL:
		qualities[instance_id] = rolled_tier
	# Ein Kunstwerk zieht seinen Effekt aus dem Pool der Schmiede (PRD Schmiede-Kunstwerke 2).
	var effects: Dictionary[String, String] = crafted.state.item_artwork_effects.duplicate()
	var forge_pool := game_content.forge_artwork_effect_pool
	if rolled_tier == ItemQuality.Tier.ARTWORK and forge_pool != null:
		effects[instance_id] = QualityRoll.draw_effect(forge_pool, rng.randf())
	var final_state := CraftingState.create(
		crafted.state.skills,
		crafted.state.holdings,
		crafted.state.account_stats,
		qualities,
		effects,
		crafted.state.quality_pity,
		crafted.state.frame_types
	)
	var refinement := roll_refinement(
		_find_essence(game_content.essence_config, additive_item_id),
		game_content.get_item(recipe.output_item_id),
		rolled_tier,
		rng,
		game_content
	)
	return ForgeResult.create(final_state, crafted.events, instance_id, rolled_tier, refinement)


## Der Wurf einer Essenz nach der Qualität (PRD Essenzen 2, 4): mit `refine_chance` bekommen
## `refine_stat_count` verschiedene, zufällige Werte des Stücks je `refine_bonus`; danach, nur an
## einem Item mit Sockeln, mit `extra_socket_two_chance` zwei, sonst mit `extra_socket_one_chance`
## einen Extra-Sockel. Ohne Essenz oder ohne Ergebnis `null`.
static func roll_refinement(
	essence: EssenceDef,
	item: ItemDef,
	tier: ItemQuality.Tier,
	rng: RandomNumberGenerator,
	game_content: GameContent
) -> ItemRefinement:
	var equipment := item as GridEquipmentItemDef
	if essence == null or equipment == null:
		return null
	var bonuses: Dictionary[Stats.StatKey, float] = {}
	if essence.refine_chance > 0.0 and rng.randf() < essence.refine_chance:
		var stat_keys := _stats_of(equipment)
		for _pick in mini(essence.refine_stat_count, stat_keys.size()):
			var picked: Stats.StatKey = stat_keys.pop_at(rng.randi_range(0, stat_keys.size() - 1))
			bonuses[picked] = essence.refine_bonus
	var extra_sockets := 0
	var socket_chances := essence.extra_socket_one_chance + essence.extra_socket_two_chance
	if socket_chances > 0.0 and SocketRules.count_for(item, tier, game_content.socket_config) > 0:
		var socket_roll := rng.randf()
		if socket_roll < essence.extra_socket_two_chance:
			extra_sockets = 2
		elif socket_roll < socket_chances:
			extra_sockets = 1
	var refinement := ItemRefinement.create(bonuses, extra_sockets)
	return null if refinement.is_empty() else refinement


## Die Werte, die das Stück überhaupt hat (in der Reihenfolge von `Stats`).
static func _stats_of(equipment: GridEquipmentItemDef) -> Array[Stats.StatKey]:
	var stat_keys: Array[Stats.StatKey] = []
	if equipment.stats == null:
		return stat_keys
	for definition in Stats.get_definitions():
		if absf(equipment.stats.get_value(definition.key)) > 0.0:
			stat_keys.append(definition.key)
	return stat_keys


static func _find_essence(essence_config: EssenceConfig, item_id: String) -> EssenceDef:
	if essence_config == null or item_id.is_empty():
		return null
	return essence_config.get_essence(item_id)


## Leert die Ausgabe ins Lager (Stücke behalten ihre Instanz-ID und damit ihre Qualität). Was keinen
## Platz findet, bleibt in der Ausgabe. Fehlschlag: FORGE_UNKNOWN_STATION, FORGE_OUTPUT_EMPTY oder
## GRID_NO_SPACE (nicht ein Stück fand Platz). Erfolg ist ein `BulkTransferPlan`.
static func plan_empty_output(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	return StationBulk.plan_empty_output(
		holdings,
		bays,
		game_content,
		Outcome.failure(ErrorCodes.FORGE_OUTPUT_EMPTY, "Das Fertig-Fach ist leer."),
		Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz für das Fertige.")
	)


static func _roll_tier(
	game_content: GameContent, additive_item_id: String, rng: RandomNumberGenerator
) -> ItemQuality.Tier:
	var chances := get_chances(
		game_content.forge_config, additive_item_id, game_content.essence_config
	)
	if chances.is_empty():
		return ItemQuality.Tier.NORMAL
	return QualityRoll.pick_tier(chances, rng.randf())


static func _get_container(
	holdings: ItemHoldings, container_id: String, game_content: GameContent
) -> ItemContainer:
	return ItemContainer.create(
		holdings.get_container_def(container_id, game_content),
		holdings.get_container_entries(container_id)
	)


static func _find_bays(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> StationBays:
	return StationBays.find(
		holdings, station_id, StationItemDef.StationType.FORGE, game_content, false
	)


static func _unknown_station_failure(station_id: String) -> Outcome:
	return Outcome.failure(
		ErrorCodes.FORGE_UNKNOWN_STATION, 'Die Schmiede "%s" liegt nicht im Lager.' % station_id
	)
