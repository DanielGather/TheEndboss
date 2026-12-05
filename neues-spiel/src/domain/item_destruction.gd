class_name ItemDestruction
extends RefCounted
## Regeln fürs Zerstören von Ausrüstung im Inventar (neu, nicht in TheIdle): Der Spieler räumt auf
## und wirft eine Ausrüstung aus einem Container (aktives Raster, Lager, Tasche) weg. Zwei reine
## Schritte wie beim Verbessern (`ItemUpgrade`):
##   1. `plan_item_destruction`  - ENTSCHEIDUNG: liegt die Instanz in einem Container, und ist es
##      Ausrüstung (Material, Taschen und Stationen lassen sich nicht wegwerfen)?
##   2. `apply_item_destruction` - AKTION: Instanz und ihre Upgrade-Stufe entfernen.
## Es gibt nichts zurück (kein Material, keine Erstattung für Upgrades). Zustand und Speichern
## gehören `GameState`.


## Entscheidet, ob die Instanz zerstört werden darf. Fehlschlag: ITEM_DESTROY_UNKNOWN_INSTANCE (sie
## liegt in keinem Container) oder ITEM_DESTROY_NOT_EQUIPMENT (weder Ausrüstung noch ein
## ungeprägtes Relikt und keine Rune), STAFF_HAS_RUNES, STAFF_LAST_ONE (der letzte Stab im Besitz)
## oder RUNE_LAST_SKILL. Eine verderbte Rune darf immer weg (ihre Daten räumt `GameState` mit
## auf). `staff_runes` sind die Runen in den Stäben (`null` = keine).
static func plan_item_destruction(
	state: ItemUpgradeState,
	instance_id: String,
	game_content: GameContent,
	staff_runes: StaffRunes = null
) -> Outcome:
	var grid_entry := state.holdings.find_entry(instance_id)
	if grid_entry == null:
		return Outcome.failure(
			ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE, "Dieses Item liegt in keinem Inventar."
		)
	var item := game_content.get_item(grid_entry.item_id)
	if item is CorruptedRuneItemDef or item is TriggerRuneItemDef:
		return Outcome.success()
	if item is RuneItemDef:
		return _check_rune_destruction(
			state.holdings, item as RuneItemDef, staff_runes, game_content
		)
	if not (item is GridEquipmentItemDef or item is RelicItemDef):
		return Outcome.failure(
			ErrorCodes.ITEM_DESTROY_NOT_EQUIPMENT,
			"Nur Ausrüstung, Relikte und Runen lassen sich zerstören."
		)
	return StaffRules.check_may_leave(
		state.holdings, [instance_id] as Array[String], game_content, staff_runes
	)


## Ein Stapel Runen darf weg, nur nicht die letzte Fertigkeits-Rune im Besitz (RUNE_LAST_SKILL):
## Ohne sie startet kein Kampf.
static func _check_rune_destruction(
	holdings: ItemHoldings,
	rune_item: RuneItemDef,
	staff_runes: StaffRunes,
	game_content: GameContent
) -> Outcome:
	if not rune_item.is_skill_rune():
		return Outcome.success()
	var socketed := staff_runes if staff_runes != null else StaffRunes.create_empty()
	var owned := RuneSocketing.count_owned_skill_runes(holdings, socketed, game_content)
	if owned > holdings.count_of(rune_item.id):
		return Outcome.success()
	return Outcome.failure(
		ErrorCodes.RUNE_LAST_SKILL, "Deine letzte Fertigkeits-Rune lässt sich nicht zerstören."
	)


## Führt die Zerstörung aus: nimmt die Instanz aus ihrem Container und streicht ihre Upgrade-Stufe.
## Gibt den neuen Zustand zurück; der übergebene bleibt unverändert.
static func apply_item_destruction(
	state: ItemUpgradeState, instance_id: String
) -> ItemUpgradeState:
	var item_upgrades: Dictionary[String, int] = state.item_upgrades.duplicate()
	item_upgrades.erase(instance_id)
	return ItemUpgradeState.create(state.holdings.without_instance(instance_id), item_upgrades)
