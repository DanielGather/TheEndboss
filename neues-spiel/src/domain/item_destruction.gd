class_name ItemDestruction
extends RefCounted
## Regeln fürs Zerstören von Ausrüstung im Inventar (neu, nicht in TheIdle): Der Spieler räumt auf
## und wirft eine Ausrüstung aus einem Container (aktives Raster, Lager, Tasche) weg. Zwei reine
## Schritte (Regel 5):
##   1. `plan_item_destruction`  - ENTSCHEIDUNG: liegt die Instanz in einem Container, und ist es
##      Ausrüstung (Material, Taschen und Stationen lassen sich nicht wegwerfen)?
##   2. `apply_item_destruction` - AKTION: Instanz entfernen.
## Es gibt nichts zurück (kein Material). Zustand und Speichern
## gehören `GameState`.


## Entscheidet, ob die Instanz zerstört werden darf. Fehlschlag: ITEM_DESTROY_UNKNOWN_INSTANCE (sie
## liegt in keinem Container) oder ITEM_DESTROY_NOT_EQUIPMENT (weder Ausrüstung noch ein
## ungeprägtes Relikt und keine Rune), STAFF_HAS_RUNES, STAFF_LAST_ONE (der letzte Stab im Besitz)
## oder RUNE_SKILL_KEPT. Eine verderbte Rune darf immer weg (ihre Daten räumt `GameState` mit
## auf). `staff_runes` sind die Runen in den Stäben (`null` = keine).
static func plan_item_destruction(
	holdings: ItemHoldings,
	instance_id: String,
	game_content: GameContent,
	staff_runes: StaffRunes = null
) -> Outcome:
	var grid_entry := holdings.find_entry(instance_id)
	if grid_entry == null:
		return Outcome.failure(
			ErrorCodes.ITEM_DESTROY_UNKNOWN_INSTANCE, "Dieses Item liegt in keinem Inventar."
		)
	var item := game_content.get_item(grid_entry.item_id)
	if item is CorruptedRuneItemDef or item is TriggerRuneItemDef:
		return Outcome.success()
	if item is RuneItemDef:
		return _check_rune_destruction(item as RuneItemDef)
	if not (item is GridEquipmentItemDef or item is RelicItemDef):
		return Outcome.failure(
			ErrorCodes.ITEM_DESTROY_NOT_EQUIPMENT,
			"Nur Ausrüstung, Relikte und Runen lassen sich zerstören."
		)
	return StaffRules.check_may_leave(
		holdings, [instance_id] as Array[String], game_content, staff_runes
	)


## Ein Stapel Runen darf weg, nur nie eine Fertigkeits-Rune (RUNE_SKILL_KEPT): Der Händler verkauft
## keine, eine zerstörte wäre für immer weg (Shop-Umbau 07.12.).
static func _check_rune_destruction(rune_item: RuneItemDef) -> Outcome:
	if not rune_item.is_skill_rune():
		return Outcome.success()
	return Outcome.failure(
		ErrorCodes.RUNE_SKILL_KEPT, "Fertigkeits-Runen lassen sich nicht zerstören."
	)


## Führt die Zerstörung aus: nimmt die Instanz aus ihrem Container. Gibt den neuen Besitz zurück;
## der übergebene bleibt unverändert.
static func apply_item_destruction(holdings: ItemHoldings, instance_id: String) -> ItemHoldings:
	return holdings.without_instance(instance_id)
