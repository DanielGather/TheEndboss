class_name StatWeightsOverride
extends ConfigOverride
## Überschreibt Felder der Ausrüstungs-Gewichtung im Dungeon (`DeepPartial<DungeonStatWeights>`): am
## Dungeon oder an einer Stufe. Beispiel: In der Prüfung zählt Lebensraub aus Ausrüstung gar nicht,
## `values.lifesteal = 0` und `overridden_fields = ["lifesteal"]`.

@export_group("Werte")
## Die Gewichte mit den überschreibenden Werten; nur die Felder aus `overridden_fields` zählen.
@export var values: DungeonStatWeights


func get_values() -> Resource:
	return values


## Zusätzlich zu den Feldpfaden müssen die Gewichte zwischen 0 und 1 liegen.
func find_problems(target: Object = null) -> Array[String]:
	var problems := super.find_problems(target)
	if values != null:
		problems.append_array(values.validate())
	return problems
