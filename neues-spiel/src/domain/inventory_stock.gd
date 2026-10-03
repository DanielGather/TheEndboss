class_name InventoryStock
extends RefCounted
## Mengen-Inventar (Ressourcen): Zu- und Abbuchen mit der 16-Slot-Grenze pro Kategorie
## (`InventoryCategory.INVENTORY_SLOT_CAP`). Eine Stelle für diese Regel: Schmelzen, Dungeon-Beute
## und Debug-Item-Geber buchen alle hierüber (inventoryStock.ts). Reine Funktion, verändert nur das
## übergebene Dictionary.


## Bucht `delta` (positiv = dazu, negativ = abziehen) auf `inventory` und verändert es dabei
## direkt (der Aufrufer übergibt eine eigene Kopie). Gibt `true` zurück, wenn gebucht wurde.
## `false`: Delta 0, unbekanntes Item, nichts zum Abziehen vorhanden oder - bei einem neuen Item -
## die Kategorie ist voll (der Gewinn verfällt dann).
static func adjust_quantity(
	inventory: Dictionary[String, int],
	item_id: String,
	delta: int,
	game_content: GameContent,
	slot_cap: int = InventoryCategory.INVENTORY_SLOT_CAP
) -> bool:
	if delta == 0:
		return false
	if inventory.has(item_id):
		inventory[item_id] += delta
		return true
	if delta <= 0:
		return false  # nichts zu entfernen von einem Slot, der nicht existiert

	var item := game_content.get_item(item_id)
	if item == null:
		return false  # unbekannte ID: der Aufrufer meldet es, die Domain loggt nicht
	if _is_category_full(
		inventory, InventoryCategory.category_for_item(item), game_content, slot_cap
	):
		return false
	inventory[item_id] = delta
	return true


## Slots mit Menge 0 zählen nicht als belegt, IDs ohne Item auch nicht.
static func _is_category_full(
	inventory: Dictionary[String, int],
	category: InventoryCategory.Category,
	game_content: GameContent,
	slot_cap: int
) -> bool:
	var distinct_owned := 0
	for owned_item_id in inventory:
		var owned_item := game_content.get_item(owned_item_id)
		if owned_item == null or inventory[owned_item_id] <= 0:
			continue
		if InventoryCategory.category_for_item(owned_item) == category:
			distinct_owned += 1
	return distinct_owned >= slot_cap
