class_name RelicItemDef
extends ItemDef
## Ein Relikt als Item im Lager (PRD_Sockel_Praegen 4.5): ein Stein 1×1 oder 1×2 (senkrecht,
## drehbar), dessen ID die des Relikts ist. Es steht in keiner `.tres`, sondern entsteht aus dem
## `RelicDef` (`RelicCatalog.get_item`); die Würfe einer Instanz stehen im Spielstand
## (`RelicHoldings`). Kategorie `RELIC`: nur im Lager erlaubt.

## Das Relikt.
var relic: RelicDef

var _shape: ItemShape


## Das Item zu diesem Relikt, in der Farbe seiner Stufe.
static func create_for(new_relic: RelicDef, tier_color: Color) -> RelicItemDef:
	var item := RelicItemDef.new()
	item.relic = new_relic
	item.id = new_relic.id
	item.display_name = new_relic.display_name
	item.short_name = new_relic.display_name
	item.color = tier_color
	item.description = new_relic.describe_ranges()
	var rows := ["X", "X"] if new_relic.size == RelicDef.Size.ONE_BY_TWO else ["X"]
	item._shape = ItemShape.from_rows(PackedStringArray(rows))
	return item


func get_shape() -> ItemShape:
	return _shape
