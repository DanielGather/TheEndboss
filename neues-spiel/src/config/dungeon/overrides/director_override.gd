class_name DirectorOverride
extends ConfigOverride
## Überschreibt Felder des Directors (`DeepPartial<DirectorConfig>`): am Dungeon und an der Stufe.
## Beispiel: `overridden_fields = ["base_credits_per_sec"]`.

@export_group("Werte")
## Die Config mit den überschreibenden Werten; nur die Felder aus `overridden_fields` zählen.
@export var values: DirectorConfig


func get_values() -> Resource:
	return values
