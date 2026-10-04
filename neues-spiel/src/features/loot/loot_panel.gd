class_name LootPanel
extends VBoxContainer
## Das Loot-Fenster (LootPanel.tsx in TheIdle): Alles, was keine Ausrüstung ist (Rohstoffe, Barren,
## Beute), liegt in einem festen Raster aus `INVENTORY_SLOT_CAP` (16) Slots, damit die Grenze auf
## einen Blick zu sehen ist, darunter "n / 16 Slots belegt".
##
## Das Panel liest nur den `GameState` (Beschluss 35): `refresh()` läuft einmal in `_ready()` und
## danach bei jedem Signal, das die Anzeige ändert. Vor dem Laden zeigt es leere Slots und
## "Noch nicht geladen". Die Reihenfolge ist die der Item-Liste im Inhalt (nicht die der Einträge im
## Inventar), damit die Slots nach dem Laden nicht springen.

const LootSlotScene = preload("res://src/features/loot/loot_slot.tscn")

@onready var _slot_grid: GridContainer = %SlotGrid
@onready var _count_label: Label = %CountLabel


func _ready() -> void:
	for slot_index in InventoryCategory.INVENTORY_SLOT_CAP:
		_slot_grid.add_child(LootSlotScene.instantiate())
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.inventory_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt ihn.
func refresh() -> void:
	if not GameState.has_game():
		_show_slots([] as Array[ItemDef], {})
		_count_label.text = "Noch nicht geladen"
		return

	var inventory := GameState.save_data.inventory
	var loot_items := _find_loot_items(inventory, GameState.game_content)
	_show_slots(loot_items, inventory)
	_count_label.text = (
		"%d / %d Slots belegt" % [loot_items.size(), InventoryCategory.INVENTORY_SLOT_CAP]
	)


## Die Items im Inventar, die ins Loot-Raster gehören: nicht Ausrüstung, Menge über 0, in der
## Reihenfolge des Inhalts.
func _find_loot_items(
	inventory: Dictionary[String, int], game_content: GameContent
) -> Array[ItemDef]:
	var loot_items: Array[ItemDef] = []
	for item in game_content.items:
		if InventoryCategory.category_for_item(item) != InventoryCategory.Category.LOOT:
			continue
		if inventory.get(item.id, 0) > 0:
			loot_items.append(item)
	return loot_items


func _show_slots(loot_items: Array[ItemDef], inventory: Dictionary[String, int]) -> void:
	for slot_index in _slot_grid.get_child_count():
		var slot := _slot_grid.get_child(slot_index) as LootSlot
		if slot_index < loot_items.size():
			var item := loot_items[slot_index]
			slot.show_item(item, inventory[item.id])
		else:
			slot.show_empty()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
