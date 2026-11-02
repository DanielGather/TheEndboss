class_name ConfigFieldPath
extends RefCounted
## Ein Pfad zu einem Feld einer Config mit Punkten, z. B. `hp.per_tier` oder `base_chance`
## (PRD_Dungeon_Skalierung 4, Overrides): Jedes Glied bis zum letzten ist ein Feld mit einer
## Resource, das letzte das gemeinte Feld. Nur Felder, die im Inspector stehen (`@export`), zählen,
## damit ein Tippfehler nicht still ins Leere läuft. Reine Funktionen (Regel 5).


## Die Resource, die das letzte Feld des Pfads besitzt, oder `null`, wenn der Pfad nicht bis dorthin
## führt (ein Glied fehlt, ist leer oder keine Resource). Das Feld selbst prüft `has_field`.
static func find_owner(root: Object, path: String) -> Object:
	var segments := path.split(".")
	var owner_object := root
	for segment_index in segments.size() - 1:
		if not _has_exported_property(owner_object, segments[segment_index]):
			return null
		var next_owner: Variant = owner_object.get(segments[segment_index])
		if not next_owner is Object:
			return null
		owner_object = next_owner
	return owner_object


## Das letzte Glied des Pfads (`per_tier` bei `hp.per_tier`).
static func get_leaf_name(path: String) -> String:
	return path.get_slice(".", path.count("."))


## Gibt es das Feld, auf das der Pfad zeigt?
static func has_field(root: Object, path: String) -> bool:
	var owner_object := find_owner(root, path)
	return owner_object != null and _has_exported_property(owner_object, get_leaf_name(path))


static func _has_exported_property(target: Object, property_name: String) -> bool:
	for property_info in target.get_property_list():
		if (
			property_info["name"] == property_name
			and property_info["usage"] & PROPERTY_USAGE_EDITOR != 0
		):
			return true
	return false
