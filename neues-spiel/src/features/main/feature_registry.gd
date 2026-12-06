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
		if feature_flags.is_replaced_by_station(feature):
			continue
		var entry := get_entry(feature)
		if entry != null:
			enabled_entries.append(entry)
	return enabled_entries


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jedes Feature hat genau einen Eintrag mit
## Beschriftung und Symbol, und ein Eintrag hat nicht Panel und Vollbild-Szene zugleich; die
## Wurzel einer Vollbild-Szene ist ein `FullscreenFeature`.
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
		if entry.icon == null:
			problems.append("entries[%d]: icon fehlt." % entry_index)
		problems.append_array(_find_scene_problems(entry_index, entry))
		if seen_features.has(entry.feature):
			problems.append(
				"Feature %s hat mehrere Einträge." % FeatureFlags.Feature.keys()[entry.feature]
			)
		seen_features[entry.feature] = true

	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		# Die Schmiede hat seit dem Item-Umbau (06.12.2026) kein Modul mehr; ihr Enum-Wert bleibt
		# nur, damit die gespeicherten Nummern der übrigen Features gleich bleiben.
		if feature == FeatureFlags.Feature.SMITHING:
			continue
		if not seen_features.has(feature):
			problems.append("Feature %s hat keinen Eintrag." % FeatureFlags.Feature.keys()[feature])
	return problems


func _find_scene_problems(entry_index: int, entry: FeatureEntry) -> Array[String]:
	var problems: Array[String] = []
	if entry.panel_scene != null and entry.fullscreen_scene != null:
		problems.append(
			"entries[%d]: panel_scene und fullscreen_scene schließen sich aus." % entry_index
		)
	if entry.fullscreen_scene != null:
		var scene_root := entry.fullscreen_scene.instantiate()
		if not scene_root is FullscreenFeature:
			problems.append(
				"entries[%d]: fullscreen_scene muss ein FullscreenFeature sein." % entry_index
			)
		scene_root.free()
	return problems
