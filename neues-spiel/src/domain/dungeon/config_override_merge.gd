class_name ConfigOverrideMerge
extends RefCounted
## Legt eine Überschreibung auf eine Config (PRD_Dungeon_Skalierung 4): Von den Feldern der
## Überschreibung (`ConfigOverride.overridden_fields`) wird jedes auf das Ziel kopiert, alles andere
## bleibt. Eine Resource oder Liste wird kopiert, nicht geteilt, damit ein späterer Pfad ins Innere
## nie die Config des Spiels verändert. Reine Funktion (Regel 5); der Aufrufer gibt ein
## Ziel, das ihm gehört (eine Kopie).


## Setzt die Felder von `field_override` auf `target`. Pfade, die es nicht gibt, überspringt es
## (`ConfigOverride.find_problems` meldet sie beim Laden); `null` ist keine Überschreibung.
static func apply(target: Object, field_override: ConfigOverride) -> void:
	if field_override == null:
		return
	var values := field_override.get_values()
	if values == null:
		return
	for field_path in field_override.overridden_fields:
		if (
			not ConfigFieldPath.has_field(values, field_path)
			or not ConfigFieldPath.has_field(target, field_path)
		):
			continue
		var source_owner := ConfigFieldPath.find_owner(values, field_path)
		var target_owner := ConfigFieldPath.find_owner(target, field_path)
		var leaf_name := ConfigFieldPath.get_leaf_name(field_path)
		target_owner.set(leaf_name, _copy_of(source_owner.get(leaf_name)))


static func _copy_of(field_value: Variant) -> Variant:
	if field_value is Resource:
		return (field_value as Resource).duplicate_deep()
	if field_value is Array:
		return (field_value as Array).duplicate()
	return field_value
