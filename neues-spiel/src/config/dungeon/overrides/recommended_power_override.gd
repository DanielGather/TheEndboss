class_name RecommendedPowerOverride
extends ConfigOverride
## Überschreibt Felder der empfohlenen Stärke (`DeepPartial<RecommendedPowerConfig>`): am Dungeon
## und an der Stufe. Beispiel: Der Turm ist schwerer, als die Formel sagt,
## `mode = TABLE` und `overridden_fields = ["mode", "table"]`.

@export_group("Werte")
## Die Config mit den überschreibenden Werten; nur die Felder aus `overridden_fields` zählen.
@export var values: RecommendedPowerConfig


func get_values() -> Resource:
	return values
