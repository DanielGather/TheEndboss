class_name EliteOverride
extends ConfigOverride
## Überschreibt Felder der Elite-Config (`DeepPartial<EliteConfig>`): am Dungeon und an der Stufe.
## Beispiel: Auf Stufe 10 der Krypta ist die Grundwahrscheinlichkeit 5 %,
## `overridden_fields = ["base_chance"]`.

@export_group("Werte")
## Die Config mit den überschreibenden Werten; nur die Felder aus `overridden_fields` zählen.
@export var values: EliteConfig


func get_values() -> Resource:
	return values
