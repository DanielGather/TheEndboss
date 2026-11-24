class_name LootListView
extends VBoxContainer
## Eine Liste von Beute (Item-ID -> Menge): je Item eine Zeile mit Symbol, Menge und Name, in der
## Reihenfolge der Items im `GameContent` (stabil, egal in welcher Reihenfolge sie fiel); eine
## unbekannte ID steht mit ihrer ID da (wie `?? itemId` der Referenz). Ein Verbrauchsgut steht mit
## seinem Symbol und Namen da (PRD_Verbrauchsgueter_Verbannen 9), ein Relikt mit seinem Stein und
## Namen in der Farbe seiner Stufe (PRD_Sockel_Praegen 9). Aus dem Ergebnis des
## Dungeon-Laufs herausgelöst, damit das Ergebnis eines Boss-Siegs sein Material genauso zeigt.
## Größe und Zeilentext kommen aus der Config des Bildschirms.

## Die Szene des Symbols eines Items.
@export var item_icon_scene: PackedScene

var _rare_rows: Array[Control] = []
var _consumables: ConsumableCatalog = null
var _relic_visual: RelicVisualConfig = null


## Zeigt diese Beute; Mengen von 0 oder weniger fehlen. `entry_format` hat die Platzhalter
## `{quantity}` und `{name}`. Seltene Items (`rare_item_ids`, PRD_Beute_Fortschrittskette 9 und 10)
## stehen oben, ihr Text in `rare_color`.
func show_loot(
	loot: Dictionary[String, int],
	game_content: GameContent,
	icon_size_px: int,
	entry_format: String,
	rare_item_ids: Dictionary[String, bool] = {},
	rare_color: Color = Color.WHITE
) -> void:
	for row in get_children():
		remove_child(row)
		row.free()
	_rare_rows.clear()
	_consumables = game_content.consumables
	_relic_visual = game_content.relics.visual if game_content.relics != null else null
	var sorted_ids := _sort_by_content(loot, game_content)
	var rare_first: Array[String] = []
	for item_id in sorted_ids:
		if rare_item_ids.has(item_id):
			rare_first.append(item_id)
	for item_id in sorted_ids:
		if not rare_item_ids.has(item_id):
			rare_first.append(item_id)
	for item_id in rare_first:
		var quantity := loot[item_id]
		if quantity <= 0:
			continue
		var row := _add_row(
			item_id, quantity, game_content.get_item(item_id), icon_size_px, entry_format
		)
		if rare_item_ids.has(item_id):
			(row.get_node("Label") as Label).add_theme_color_override(&"font_color", rare_color)
			_rare_rows.append(row)


## Hängt eine Zeile mit diesem Goldbetrag an (nach `show_loot`; Gold ist kein Item).
func add_gold(gold_amount: int, gold_ui: SaleUiConfig, icon_size_px: int) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	var icon := TextureRect.new()
	icon.texture = gold_ui.coins_icon
	icon.modulate = gold_ui.gold_color
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * icon_size_px
	row.add_child(icon)
	var label := Label.new()
	label.name = "Label"
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.text = gold_ui.format_gold(gold_amount)
	label.add_theme_color_override(&"font_color", gold_ui.gold_color)
	row.add_child(label)


## Die Zeilen seltener Items (zum Aufblitzen).
func get_rare_rows() -> Array[Control]:
	return _rare_rows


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
) -> HBoxContainer:
	var row := HBoxContainer.new()
	add_child(row)
	var display_name := item.display_name if item != null else item_id
	var relic_item := item as RelicItemDef
	var relic_color := Color.WHITE
	if relic_item != null and _relic_visual != null:
		relic_color = _relic_visual.get_tier_color(relic_item.relic.tier)
		var gem := RelicGemIcon.new()
		row.add_child(gem)
		gem.setup(relic_item.relic, relic_color)
		gem.custom_minimum_size = Vector2.ONE * icon_size_px
	elif item != null:
		var icon := item_icon_scene.instantiate() as ItemIcon
		icon.icon_size_px = icon_size_px
		row.add_child(icon)
		icon.show_item(item)
	elif _consumables != null and _consumables.has_consumable(item_id):
		var consumable := _consumables.get_consumable(item_id)
		var consumable_icon := ConsumableIcon.new()
		row.add_child(consumable_icon)
		consumable_icon.setup(consumable, icon_size_px)
		display_name = consumable.display_name
	var label := Label.new()
	label.name = "Label"
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.text = entry_format.format({"quantity": str(quantity), "name": display_name})
	if relic_item != null:
		label.add_theme_color_override(&"font_color", relic_color)
	row.add_child(label)
	return row
