class_name SmelterCraft
extends RefCounted
## Der Schmelzofen als Station (PRD Inventar 5.2). Er hat drei Fächer: Eingabe (Erz), Zusatz
## (Glutkohle) und Ausgabe (Barren). Drei reine Schritte im Muster `plan_*` (Regel 5), kein I/O,
## keine Zeit; Zustand und Speichern gehören `GameState`:
##   1. `plan_fill_ore`     - alles Erz aus Lager und Taschen in die Eingabe legen
##   2. `smelt`             - Erz (und Kohle) aus den Fächern verbrauchen, Barren in die Ausgabe,
##                            XP gutschreiben; sofort, ohne Produktionszeit
##   3. `plan_empty_output` - die Ausgabe in Taschen und Lager leeren
## Welches Erz zu welchem Barren wird, was es kostet und welches Level es braucht, steht in den
## Schmelz-Rezepten (`SmeltingRecipeDef`); was Glutkohle bringt, in der `SmelterConfig`. Material in
## den Fächern zählt für andere Berufe nicht (`ItemHoldings.get_quantities`).


## Die drei Fächer einer Schmelzofen-Instanz als Container-Namen.
class _Bays:
	extends RefCounted
	var input_id: String
	var additive_id: String
	var output_id: String


## Legt alles Erz aus Lager und Taschen in die Eingabe des Ofens (die Stapel, die der Filter der
## Eingabe annimmt). Passt nicht alles hinein, bleibt der Rest liegen. Erfolg ist ein
## `BulkTransferPlan`. Fehlschlag: SMELTER_UNKNOWN_STATION, SMELTER_NO_ORE (nirgends Erz) oder
## SMELTER_INPUT_FULL (die Eingabe nimmt keinen Stapel mehr an).
static func plan_fill_ore(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)

	var input_def := holdings.get_container_def(bays.input_id, game_content)
	var ore_stack_ids := _find_loose_stack_ids(holdings, input_def, game_content)
	if ore_stack_ids.is_empty():
		return Outcome.failure(ErrorCodes.SMELTER_NO_ORE, "Es gibt kein Erz zum Einfüllen.")

	var updated := holdings
	var moved_count := 0
	for stack_id in ore_stack_ids:
		var transfer := InventoryTransfer.plan_insert_into_container(
			updated, stack_id, bays.input_id, game_content
		)
		if transfer.is_ok:
			updated = (transfer as TransferPlan).holdings
			moved_count += (transfer as TransferPlan).moved_count
	if moved_count == 0:
		return Outcome.failure(ErrorCodes.SMELTER_INPUT_FULL, "Die Eingabe des Ofens ist voll.")
	return BulkTransferPlan.create(updated, moved_count)


## Schmilzt bis zu `max_ingots` Barren, einen nach dem anderen. Jeder Barren nimmt das Erz des
## ersten Rezepts, für das genug in der Eingabe liegt und das Level reicht (Reihenfolge der Rezepte
## in der Config), und wenn Glutkohle im Zusatzfach liegt und dadurch Erz spart, auch Kohle. Er
## landet in der Ausgabe; ist sie voll, hört das Schmelzen auf (`stop_code`). Erfolg ist ein
## `SmeltResult` mit dem neuen Zustand. Fehlschlag, wenn nicht ein einziger Barren entsteht:
## SMELTER_UNKNOWN_STATION, RECIPE_LEVEL_TOO_LOW (Erz da, aber das Level reicht nicht),
## SMELTER_OUTPUT_FULL oder SMELTER_NOTHING_TO_SMELT (nicht genug Erz).
static func smelt(
	state: CraftingState, station_id: String, max_ingots: int, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(state.holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)

	var current_state := state
	var events: Array[GameEvent] = []
	var ingots_made := 0
	var stop_outcome: Outcome = null
	while ingots_made < max_ingots:
		var step := _smelt_one(current_state, bays, game_content)
		if not step.is_ok:
			stop_outcome = step
			break
		var crafted := step as _SmeltStep
		current_state = crafted.craft_result.state
		events.append_array(crafted.craft_result.events)
		ingots_made += crafted.ingots_made

	if ingots_made == 0:
		return stop_outcome
	var stop_code := ""
	if stop_outcome != null and stop_outcome.code == ErrorCodes.SMELTER_OUTPUT_FULL:
		stop_code = stop_outcome.code
	return SmeltResult.create(current_state, events, ingots_made, stop_code)


## Leert die Ausgabe: Die Barren gehen in passende Taschen, dann ins Lager (wie Beute). Was nirgends
## Platz findet, bleibt in der Ausgabe. Erfolg ist ein `BulkTransferPlan`. Fehlschlag:
## SMELTER_UNKNOWN_STATION, SMELTER_OUTPUT_EMPTY (nichts zu leeren) oder GRID_NO_SPACE (nicht ein
## Stück fand Platz).
static func plan_empty_output(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	var output_entries := holdings.get_container_entries(bays.output_id)
	if output_entries.is_empty():
		return Outcome.failure(ErrorCodes.SMELTER_OUTPUT_EMPTY, "Die Ausgabe ist leer.")

	var updated := holdings
	var moved_count := 0
	for output_entry in output_entries:
		var insertion := updated.with_material_added(
			output_entry.item_id, output_entry.count, game_content
		)
		moved_count += output_entry.count - insertion.leftover_count
		updated = _with_output_stack_reduced(
			insertion.holdings, bays.output_id, output_entry, insertion.leftover_count
		)
	if moved_count == 0:
		return Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz für die Barren.")
	return BulkTransferPlan.create(updated, moved_count)


## Ein Barren: Erfolg ist ein `_SmeltStep`, Fehlschlag SMELTER_OUTPUT_FULL, RECIPE_LEVEL_TOO_LOW
## oder SMELTER_NOTHING_TO_SMELT.
static func _smelt_one(state: CraftingState, bays: _Bays, game_content: GameContent) -> Outcome:
	var holdings := state.holdings
	var level := state.skills.smelting.level
	var is_level_blocking := false
	for recipe in game_content.smelting_recipes:
		var input_container := _get_container(holdings, bays.input_id, game_content)
		var additive_container := _get_container(holdings, bays.additive_id, game_content)
		var ore_costs := _get_ore_costs(recipe, additive_container, game_content)
		if not _has_ore(input_container, ore_costs):
			continue
		if not Eligibility.meets_level_requirement(level, recipe.required_level):
			is_level_blocking = true
			continue

		var after_input := input_container
		for ore_item_id in ore_costs.costs:
			after_input = after_input.take(ore_item_id, ore_costs.costs[ore_item_id]).container
		var after_additive := additive_container
		if ore_costs.coal_used > 0:
			after_additive = (
				additive_container
				. take(game_content.smelter_config.coal_item_id, ore_costs.coal_used)
				. container
			)

		var id_source := InstanceIdSource.create(
			ItemHoldings.STACK_ID_PREFIX.trim_suffix("-"), holdings.next_stack_number
		)
		var output_container := _get_container(holdings, bays.output_id, game_content)
		var insertion := output_container.insert_entry(
			GridItemEntry.create(
				id_source.next_id(), recipe.output_item_id, 0, 0, 0, false, recipe.output_quantity
			),
			game_content,
			id_source
		)
		if insertion.leftover_count > 0:
			return Outcome.failure(ErrorCodes.SMELTER_OUTPUT_FULL, "Die Ausgabe ist voll.")

		var holdings_after := (
			holdings
			. with_container_entries(bays.input_id, after_input.entries)
			. with_container_entries(bays.additive_id, after_additive.entries)
			. with_container_entries(bays.output_id, insertion.container.entries)
			. with_next_stack_number(id_source.next_counter)
		)
		var craft_result := SmeltingCraft.apply_smelting_craft(
			state, SmeltingCraftPlan.create(recipe, holdings_after), game_content
		)
		return _SmeltStep.create(craft_result, recipe.output_quantity)
	if is_level_blocking:
		return Outcome.failure(ErrorCodes.RECIPE_LEVEL_TOO_LOW, "Das Level reicht nicht.")
	return Outcome.failure(ErrorCodes.SMELTER_NOTHING_TO_SMELT, "Nicht genug Erz im Ofen.")


## Was ein Barren dieses Rezepts kostet: das Erz je Zutat und die Kohle. Liegt genug Glutkohle im
## Zusatzfach und spart sie Erz, kostet die erste Zutat weniger (mindestens 1).
static func _get_ore_costs(
	recipe: SmeltingRecipeDef, additive_container: ItemContainer, game_content: GameContent
) -> _OreCosts:
	var ore_costs := _OreCosts.new()
	for recipe_input in recipe.inputs:
		ore_costs.costs[recipe_input.item_id] = recipe_input.quantity
	if recipe.inputs.is_empty():
		return ore_costs

	var smelter_config := game_content.smelter_config
	var first_input := recipe.inputs[0]
	var cost_with_coal := maxi(1, first_input.quantity - smelter_config.coal_ore_saving)
	var has_coal := (
		additive_container.count_of(smelter_config.coal_item_id) >= smelter_config.coal_per_ingot
	)
	if has_coal and cost_with_coal < first_input.quantity:
		ore_costs.costs[first_input.item_id] = cost_with_coal
		ore_costs.coal_used = smelter_config.coal_per_ingot
	return ore_costs


static func _has_ore(input_container: ItemContainer, ore_costs: _OreCosts) -> bool:
	if ore_costs.costs.is_empty():
		return false
	for ore_item_id in ore_costs.costs:
		if input_container.count_of(ore_item_id) < ore_costs.costs[ore_item_id]:
			return false
	return true


## Die Stapel in Lager und Taschen (nicht in Fächern), die der Filter annimmt.
static func _find_loose_stack_ids(
	holdings: ItemHoldings, container_def: ContainerDef, game_content: GameContent
) -> Array[String]:
	var stack_ids: Array[String] = []
	var loose_entries: Array[GridItemEntry] = []
	loose_entries.append_array(holdings.storage_grid)
	for container_id in holdings.bag_contents:
		if not ContainerIds.is_compartment(container_id):
			loose_entries.append_array(holdings.get_bag_entries(container_id))
	for loose_entry in loose_entries:
		var item := game_content.get_item(loose_entry.item_id)
		if item is StackableItemDef and container_def.accepts(item):
			stack_ids.append(loose_entry.instance_id)
	return stack_ids


static func _with_output_stack_reduced(
	holdings: ItemHoldings, output_id: String, output_entry: GridItemEntry, remaining_count: int
) -> ItemHoldings:
	var output_entries: Array[GridItemEntry] = []
	for container_entry in holdings.get_container_entries(output_id):
		if container_entry.instance_id != output_entry.instance_id:
			output_entries.append(container_entry)
		elif remaining_count > 0:
			output_entries.append(container_entry.with_count(remaining_count))
	return holdings.with_container_entries(output_id, output_entries)


static func _get_container(
	holdings: ItemHoldings, container_id: String, game_content: GameContent
) -> ItemContainer:
	return ItemContainer.create(
		holdings.get_container_def(container_id, game_content),
		holdings.get_container_entries(container_id)
	)


## Die Fächer des Ofens mit dieser Instanz-ID; null, wenn sie kein Schmelzofen im Lager ist.
static func _find_bays(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> _Bays:
	var station_entry := holdings.find_entry(station_id)
	if station_entry == null or holdings.find_container_id(station_id) != ContainerIds.STORAGE:
		return null
	var station_def := game_content.get_item(station_entry.item_id) as StationItemDef
	if station_def == null or station_def.station_type != StationItemDef.StationType.SMELTER:
		return null
	var input := station_def.get_compartment_by_role(StationCompartmentDef.Role.INPUT)
	var additive := station_def.get_compartment_by_role(StationCompartmentDef.Role.ADDITIVE)
	var output := station_def.get_compartment_by_role(StationCompartmentDef.Role.OUTPUT)
	if input == null or additive == null or output == null:
		return null
	var bays := _Bays.new()
	bays.input_id = ContainerIds.of_compartment(station_id, input.id)
	bays.additive_id = ContainerIds.of_compartment(station_id, additive.id)
	bays.output_id = ContainerIds.of_compartment(station_id, output.id)
	return bays


static func _unknown_station_failure(station_id: String) -> Outcome:
	return Outcome.failure(
		ErrorCodes.SMELTER_UNKNOWN_STATION,
		'Der Schmelzofen "%s" liegt nicht im Lager.' % station_id
	)


## Was ein Barren kostet (Erz je Item-ID, Kohle).
class _OreCosts:
	extends RefCounted
	var costs: Dictionary[String, int] = {}
	var coal_used: int = 0


## Erfolg von `_smelt_one`: das Ergebnis des Herstellens und wie viele Barren entstanden sind.
class _SmeltStep:
	extends Outcome
	var craft_result: CraftResult
	var ingots_made: int

	func _init() -> void:
		super(true, "", "")

	static func create(result: CraftResult, made: int) -> _SmeltStep:
		var step := _SmeltStep.new()
		step.craft_result = result
		step.ingots_made = made
		return step
