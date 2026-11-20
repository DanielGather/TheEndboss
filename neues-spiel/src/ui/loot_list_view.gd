class_name LootListView
extends VBoxContainer
## Eine Liste von Beute (Item-ID -> Menge): je Item eine Zeile mit Symbol, Menge und Name, in der
## Reihenfolge der Items im `GameContent` (stabil, egal in welcher Reihenfolge sie fiel); eine
## unbekannte ID steht mit ihrer ID da (wie `?? itemId` der Referenz). Aus dem Ergebnis des
## Dungeon-Laufs herausgelöst, damit das Ergebnis eines Boss-Siegs sein Material genauso zeigt.
## Größe und Zeilentext kommen aus der Config des Bildschirms.

## Die Szene des Symbols eines Items.
@export var item_icon_scene: PackedScene


## Zeigt diese Beute; Mengen von 0 oder weniger fehlen. `entry_format` hat die Platzhalter
## `{quantity}` und `{name}`.
func show_loot(
	loot: Dictionary[String, int],
	game_content: GameContent,
	icon_size_px: int,
	entry_format: String
) -> void:
	for row in get_children():
		remove_child(row)
		row.free()
	for item_id in _sort_by_content(loot, game_content):
		var quantity := loot[item_id]
		if quantity <= 0:
			continue
		_add_row(item_id, quantity, game_content.get_item(item_id), icon_size_px, entry_format)


## Die Zeilen, die gerade zu sehen sind (Menge und Name).
func get_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in get_children():
		texts.append((row.get_node("Label") as Label).text)
	return texts


func _sort_by_content(loot: Dictionary[String, int], game_content: GameContent) -> Array[String]:
	var sorted_ids: Array[String] = []
	for item in game_content.items:
		if loot.has(item.id):
			sorted_ids.append(item.id)
	for item_id in loot:
		if not sorted_ids.has(item_id):
			sorted_ids.append(item_id)
	return sorted_ids


## Eine Zeile: erst eingehängt, dann gefüllt (das Symbol braucht seine Kinder, Abschnitt 21).
func _add_row(
	item_id: String, quantity: int, item: ItemDef, icon_size_px: int, entry_format: String
) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	if item != null:
		var icon := item_icon_scene.instantiate() as ItemIcon
		icon.icon_size_px = icon_size_px
		row.add_child(icon)
		icon.show_item(item)
	var label := Label.new()
	label.name = "Label"
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.text = entry_format.format(
		{"quantity": str(quantity), "name": item.display_name if item != null else item_id}
	)
	row.add_child(label)
