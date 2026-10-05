class_name FeatureEntry
extends Resource
## Ein Eintrag der Navigation (`FeatureRegistryEntry` in featureRegistry.ts in TheIdle): welches
## Feature, wie der Knopf heißt und welches Panel er zeigt. Ein Eintrag ohne Panel (`panel_scene`
## leer) zeigt den Platzhalter "kommt später".

@export_group("Eintrag")
## Das Feature, zu dem der Eintrag gehört (Schalter in `FeatureFlags`).
@export var feature: FeatureFlags.Feature = FeatureFlags.Feature.SMELTING
## Beschriftung des Navigationsknopfs.
@export var label: String = ""
## Die Szene des Panels. Leer = das Feature ist noch nicht gebaut (Platzhalter).
@export var panel_scene: PackedScene = null

@export_group("Layout")
## Zeigt die Hauptszene neben dem Panel die Seitenspalte (Loot-Fenster und im Debug-Build der
## Item-Geber)? Aus für ein Panel, das die ganze Breite braucht (Charakter: Raster, Lager und
## Verbessern-Fenster in einer Zeile).
@export var shows_side_column: bool = true


## Hat das Feature schon ein eigenes Panel?
func is_built() -> bool:
	return panel_scene != null
