class_name TriggerRuneItemDef
extends StackableItemDef
## Eine Auslöser-Rune als Item im Lager (PRD Zauber, Auslöser, Runenwörter 5.3): ein Feld,
## stapelbar je Rune und Stufe, wie eine Unterstützungs-Rune. Sie steht in keiner `.tres`, sondern
## entsteht aus ihrer Definition (`RuneCatalog`). Sie wirkt nur im Auslöser-Platz eines Boss-Stabs.

## Die Auslöser-Rune.
var trigger_rune: TriggerRuneDef
## Die Stufe (ab 1).
var level: int = 1


## Die Item-ID dieser Auslöser-Rune auf dieser Stufe (dieselbe Form wie bei Unterstützungs-Runen;
## die Kennungen sind über alle Runen eindeutig).
static func item_id_for(rune_id: StringName, rune_level: int) -> String:
	return RuneItemDef.support_item_id(rune_id, rune_level)


static func create(rune: TriggerRuneDef, rune_level: int, config: RuneConfig) -> TriggerRuneItemDef:
	var item := TriggerRuneItemDef.new()
	item.trigger_rune = rune
	item.level = rune_level
	item.id = item_id_for(rune.id, rune_level)
	item.display_name = config.support_item_name_format.format(
		{"name": rune.display_name, "level": str(rune_level)}
	)
	item.short_name = rune.display_name
	item.description = rune.description
	item.color = rune.accent_color
	item.icon_ref = item.id
	item.stack_max = config.stack_max
	return item
