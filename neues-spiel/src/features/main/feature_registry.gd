class_name FeatureRegistry
extends Resource
## Die Navigation der Hauptszene (`FEATURE_REGISTRY` in featureRegistry.ts in TheIdle): ein Eintrag
## je Feature mit Beschriftung und Panel. Die Hauptszene ist die einzige Stelle, die jedes Feature
## kennt. Ein neues Feature ist ein Eintrag in `FeatureFlags.Feature` und einer hier.
##
## Welche Einträge erscheinen, bestimmen die `FeatureFlags` aus dem `GameContent`; die Reihenfolge
## ist die des Enums.

@export_group("Navigation")
## Ein Eintrag je Feature.
@export var entries: Array[FeatureEntry] = []


## Der Eintrag dieses Features, oder null, wenn es keinen gibt.
func get_entry(feature: FeatureFlags.Feature) -> FeatureEntry:
	for entry in entries:
		if entry != null and entry.feature == feature:
			return entry
	return null


## Die Einträge der eingeschalteten Features in der Reihenfolge des Enums.
func get_enabled_entries(feature_flags: FeatureFlags) -> Array[FeatureEntry]:
	var enabled_entries: Array[FeatureEntry] = []
	for feature in feature_flags.get_enabled_features():
		var entry := get_entry(feature)
		if entry != null:
			enabled_entries.append(entry)
	return enabled_entries


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jedes Feature hat genau einen Eintrag mit
## Beschriftung.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_features: Dictionary[FeatureFlags.Feature, bool] = {}
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null:
			problems.append("entries[%d] fehlt." % entry_index)
			continue
		if entry.label.is_empty():
			problems.append("entries[%d]: label fehlt." % entry_index)
		if seen_features.has(entry.feature):
			problems.append(
				"Feature %s hat mehrere Einträge." % FeatureFlags.Feature.keys()[entry.feature]
			)
		seen_features[entry.feature] = true

	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		if not seen_features.has(feature):
			problems.append("Feature %s hat keinen Eintrag." % FeatureFlags.Feature.keys()[feature])
	return problems
