class_name InventoryCategory
extends RefCounted
## Kategorien des Mengen-Inventars (inventoryCategories.ts). Jede Kategorie hat ihre eigene Grenze
## von `INVENTORY_SLOT_CAP` verschiedenen Items.

enum Category {
	EQUIPMENT,
	LOOT,
}

## Wie viele verschiedene Items eine Kategorie halten kann. Die Menge eines Items ist unbegrenzt.
const INVENTORY_SLOT_CAP: int = 16


## Ausrüstung hat eine eigene Kategorie, alles andere (Erze, Barren) ist Beute.
static func category_for_item(item: ItemDef) -> Category:
	if item is GridEquipmentItemDef:
		return Category.EQUIPMENT
	return Category.LOOT
