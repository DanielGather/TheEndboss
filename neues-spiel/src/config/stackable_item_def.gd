class_name StackableItemDef
extends ItemDef
## Rohstoffe und Barren: stapelbar, liegen als Menge im Inventar und nicht im Raster. Deshalb gibt
## es hier weder Ausrüstungsart noch Form noch Stats (StackableItemDef in items.config.ts).

@export_group("Stapel")
## Wie viele von diesem Item auf ein Feld passen (PRD Inventar 4.5). Pflicht, mindestens 1.
@export var stack_max: int = 50


func validate() -> Array[String]:
	var problems := super.validate()
	if stack_max < 1:
		problems.append("stack_max muss mindestens 1 sein (ist %d)." % stack_max)
	return problems


## Ein Stapel belegt ein Feld.
func get_shape() -> ItemShape:
	return ItemShape.from_rows(PackedStringArray([ItemShape.OCCUPIED_SYMBOL]))
