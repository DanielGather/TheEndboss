class_name JewelerCraft
extends RefCounted
## Die Juwelier-Station (PRD Inventar 5.5). Sie hat zwei Fächer: Barren (Eingabe) und Fertig
## (Ausgabe), kein Zusatzfach. Reine Schritte im Muster `plan_*` (Regel 5), kein I/O, keine Zeit,
## der Zufall kommt als Parameter; Zustand und Speichern gehören `GameState`:
##   1. `plan_fill_ingots`  - alle Barren aus Lager und Taschen in die Eingabe legen
##   2. `craft`             - ein Rezept herstellen: Barren aus der Eingabe, der Rahmen oder das
##                            Schmuckstück in die Ausgabe, XP gutschreiben
##   3. `plan_empty_output` - das Fertige ins Lager räumen
## Die Regeln des Juweliers (Qualität nach Level-Abstand, Meisterwerk-Garantie, Kunstwerk-Effekte,
## XP) bleiben die von `JewelcraftingCraft`; die Station ändert nur, woher das Material kommt und
## wohin das Stück geht.


## Legt alle Barren aus Lager und Taschen in die Eingabe. Fehlschlag: JEWELER_UNKNOWN_STATION,
## JEWELER_NO_INGOTS (nirgends Barren) oder JEWELER_INPUT_FULL. Erfolg ist ein `BulkTransferPlan`.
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
		Outcome.failure(ErrorCodes.JEWELER_NO_INGOTS, "Es gibt keine Barren zum Einfüllen."),
		Outcome.failure(ErrorCodes.JEWELER_INPUT_FULL, "Das Barren-Fach des Juweliers ist voll.")
	)


## Stellt das Rezept einmal her. Das Material kommt aus der Eingabe, das Stück bekommt die
## Instanz-ID `crafted-<n>` und (Schmuck) eine gewürfelte Qualität und liegt in der Ausgabe. Erfolg
## ist ein `JewelerResult`. Fehlschlag, in dieser Reihenfolge: JEWELER_UNKNOWN_STATION,
## JEWELCRAFTING_UNKNOWN_RECIPE, JEWELCRAFTING_LEVEL_TOO_LOW, JEWELCRAFTING_MISSING_MATERIALS (zu
## wenig Barren in der Eingabe), JEWELER_OUTPUT_FULL (kein Platz in der Ausgabe; dann wird nichts
## verbraucht).
static func craft(
	state: CraftingState,
	station_id: String,
	recipe_id: String,
	rng: RandomNumberGenerator,
	game_content: GameContent,
	forced_roll: QualityRollResult = null
) -> Outcome:
	var bays := _find_bays(state.holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	var recipe := game_content.get_jewelcrafting_recipe(recipe_id)
	if recipe == null:
		return Outcome.failure(
			ErrorCodes.JEWELCRAFTING_UNKNOWN_RECIPE, "Unbekanntes Rezept: %s" % recipe_id
		)
	if not Eligibility.meets_level_requirement(
		state.skills.jewelcrafting.level, recipe.required_level
	):
		return Outcome.failure(
			ErrorCodes.JEWELCRAFTING_LEVEL_TOO_LOW,
			"Benötigt Juwelier-Level %d" % recipe.required_level
		)

	var holdings := state.holdings
	var input_container := _get_container(holdings, bays.input_id, game_content)
	for recipe_input in recipe.inputs:
		if input_container.count_of(recipe_input.item_id) < recipe_input.quantity:
			return Outcome.failure(
				ErrorCodes.JEWELCRAFTING_MISSING_MATERIALS, "Nicht genug Barren beim Juwelier"
			)
		input_container = (
			input_container.take(recipe_input.item_id, recipe_input.quantity).container
		)

	var instance_id := (
		"%s%d"
		% [JewelcraftingCraft.INSTANCE_ID_PREFIX, state.account_stats.equipment_crafted_count]
	)
	var id_source := InstanceIdSource.create(
		ItemHoldings.STACK_ID_PREFIX.trim_suffix("-"), holdings.next_stack_number
	)
	var insertion := _get_container(holdings, bays.output_id, game_content).insert_entry(
		GridItemEntry.create(instance_id, recipe.output_item_id, 0, 0, 0), game_content, id_source
	)
	if insertion.leftover_count > 0:
		return Outcome.failure(ErrorCodes.JEWELER_OUTPUT_FULL, "Das Fertig-Fach ist voll")

	var holdings_after := (
		holdings
		. with_container_entries(bays.input_id, input_container.entries)
		. with_container_entries(bays.output_id, insertion.container.entries)
	)
	var crafted := JewelcraftingCraft.apply_jewelcrafting_craft(
		state, JewelcraftingCraftPlan.create(recipe, holdings_after), game_content, rng, forced_roll
	)
	return JewelerResult.create(crafted.state, crafted.events, instance_id)


## Leert die Ausgabe ins Lager (Stücke behalten ihre Instanz-ID und damit ihre Qualität). Was keinen
## Platz findet, bleibt in der Ausgabe. Fehlschlag: JEWELER_UNKNOWN_STATION, JEWELER_OUTPUT_EMPTY
## oder GRID_NO_SPACE (nicht ein Stück fand Platz). Erfolg ist ein `BulkTransferPlan`.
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
		Outcome.failure(ErrorCodes.JEWELER_OUTPUT_EMPTY, "Das Fertig-Fach ist leer."),
		Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz für das Fertige.")
	)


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
		holdings, station_id, StationItemDef.StationType.JEWELER, game_content, false
	)


static func _unknown_station_failure(station_id: String) -> Outcome:
	return Outcome.failure(
		ErrorCodes.JEWELER_UNKNOWN_STATION,
		'Die Juwelier-Station "%s" liegt nicht im Lager.' % station_id
	)
