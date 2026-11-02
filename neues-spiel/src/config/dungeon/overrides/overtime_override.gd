class_name OvertimeOverride
extends ConfigOverride
## Überschreibt Felder der Druckphase (`DeepPartial<OvertimeConfig>`): am Dungeon. Beispiel: Ein
## Endlos-Dungeon schaltet sie ein, `overridden_fields = ["enabled"]`.

@export_group("Werte")
## Die Config mit den überschreibenden Werten; nur die Felder aus `overridden_fields` zählen.
@export var values: OvertimeConfig


func get_values() -> Resource:
	return values
