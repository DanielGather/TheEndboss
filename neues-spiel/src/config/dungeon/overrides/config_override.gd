@abstract class_name ConfigOverride
extends Resource
## Basis aller Überschreibungen (`DeepPartial<...>` in PRD_Dungeon_Skalierung 4). GDScript kennt
## keine optionalen Felder; deshalb trägt eine Überschreibung eine vollständige, typisierte Config
## (`values` der Unterklasse) und eine Liste, WELCHE Felder davon gelten (`overridden_fields`). Alle
## anderen Felder von `values` sind nur Platzhalter und werden ignoriert, der Wert kommt dann aus
## der Ebene darunter. Jede Art ist eine eigene Klasse (Regel 4): `EnemyScalingOverride`,
## `DirectorOverride`, `EliteOverride`, `EnemyBaseOverride`.

@export_group("Felder")
## Die Felder von `values`, die überschrieben werden, als Pfade mit Punkten. Ein Pfad bis zu einer
## Resource ersetzt sie komplett (z. B. `hp.per_tier` ersetzt die ganze Kurve), ein Pfad bis
## ins Innere nur dieses Feld (z. B. `hp.per_tier.factor`). Listen werden immer komplett
## ersetzt. Beispiel: `["hp.per_tier"]`.
@export var overridden_fields: PackedStringArray = PackedStringArray()

## Die Config mit den überschreibenden Werten.
@abstract func get_values() -> Resource


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Mit `target` wird zusätzlich geprüft, dass
## jedes Feld auch am Ziel existiert (ein Schützen-Feld gibt es an einem Nahkämpfer nicht).
func find_problems(target: Object = null) -> Array[String]:
	var problems: Array[String] = []
	var values := get_values()
	if values == null:
		problems.append("values fehlt.")
		return problems
	if overridden_fields.is_empty():
		problems.append("overridden_fields ist leer: Die Überschreibung ändert nichts.")
	for field_path in overridden_fields:
		if not ConfigFieldPath.has_field(values, field_path):
			problems.append(
				'Feld "%s" gibt es in values nicht (oder ein Glied davor ist leer).' % field_path
			)
		elif target != null and not ConfigFieldPath.has_field(target, field_path):
			problems.append('Feld "%s" gibt es am Ziel nicht.' % field_path)
	return problems
