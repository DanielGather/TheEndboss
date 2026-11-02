class_name EnemyScalingOverride
extends ConfigOverride
## Überschreibt Felder der Gegner-Skalierung (`DeepPartial<EnemyScalingConfig>`): am Gegnertyp
## (`EnemyDef.scaling`), am Dungeon, am Dungeon-Gegner und an der Stufe. Beispiel: Die Magier
## wachsen nur um 12 % je Stufe, `overridden_fields = ["hp.per_tier"]`.

@export_group("Werte")
## Die Config mit den überschreibenden Werten; nur die Felder aus `overridden_fields` zählen.
@export var values: EnemyScalingConfig


func get_values() -> Resource:
	return values
