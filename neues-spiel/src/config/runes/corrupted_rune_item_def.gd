class_name CorruptedRuneItemDef
extends ItemDef
## Eine verderbte Rune als Item im Lager (PRD Barriere/Schwarzglut/Verderben 6.6, Muster
## `RelicItemDef`): ein Feld, nicht stapelbar. Jedes Stück hat seine eigene Instanz-ID, unter der
## `CorruptedRunes` seine Daten (Bonus, gewürfeltes Element) führt; die Item-ID nennt nur Rune und
## Stufe. Es steht in keiner `.tres`, sondern entsteht je Unterstützungs-Rune und Stufe bis
## `RuneConfig.max_item_level` aus dem Katalog (`RuneCatalog.get_corrupted_item`). Kategorie
## Material wie die Runen-Stapel: Lager und Taschen, nie das aktive Raster.

const ID_PREFIX: String = "corrupted_rune_"

## Die Unterstützungs-Rune.
var support_rune: SupportRuneDef
## Ihre Stufe als Item.
var level: int = 1


## Die Item-ID einer verderbten Rune dieser Kennung auf dieser Stufe.
static func item_id_for(rune_id: StringName, rune_level: int) -> String:
	return "%s%s_%d" % [ID_PREFIX, rune_id, rune_level]


## Das Item dieser Rune auf dieser Stufe. Über `RuneConfig.max_level` (Überladen) zeigt es das Bild
## der höchsten Stufe, die es als Stapel gibt.
static func create(
	rune: SupportRuneDef, rune_level: int, config: RuneConfig
) -> CorruptedRuneItemDef:
	var item := CorruptedRuneItemDef.new()
	item.support_rune = rune
	item.level = rune_level
	item.id = item_id_for(rune.id, rune_level)
	item.display_name = config.corrupted_item_name_format.format(
		{"name": rune.display_name, "level": str(rune_level)}
	)
	item.short_name = rune.display_name
	item.description = rune.description
	item.color = rune.accent_color
	item.icon_ref = RuneItemDef.support_item_id(rune.id, mini(rune_level, config.max_level))
	return item


## Ein Feld.
func get_shape() -> ItemShape:
	return ItemShape.from_rows(PackedStringArray([ItemShape.OCCUPIED_SYMBOL]))
