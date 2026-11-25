class_name FeatureEntry
extends Resource
## Ein Eintrag der Navigation (`FeatureRegistryEntry` in featureRegistry.ts in TheIdle): welches
## Feature, wie der Knopf heißt und was er zeigt: ein Panel (`panel_scene`) oder eine Szene, die das
## ganze Fenster füllt (`fullscreen_scene`, die Boss-Arena), nie beides. Ein Eintrag ohne beides
## zeigt den Platzhalter "kommt später". In der Seitenleiste steht er in seiner Gruppe
## (`nav_group`) mit seinem Symbol (PRD UI-Überarbeitung, Etappe 4).

## Die Gruppen der Seitenleiste, in dieser Reihenfolge; die Überschriften stehen in der
## `NavigationUiConfig`. `KNOWLEDGE` hat keine: Sie steht ganz unten, über der Fußleiste.
enum NavGroup { COMBAT, CHARACTER, CRAFTING, TRADE, ACCOUNT, KNOWLEDGE }

@export_group("Eintrag")
## Das Feature, zu dem der Eintrag gehört (Schalter in `FeatureFlags`).
@export var feature: FeatureFlags.Feature = FeatureFlags.Feature.SMELTING
## Beschriftung des Navigationsknopfs.
@export var label: String = ""
## Die Szene des Panels. Leer = das Feature ist noch nicht gebaut (Platzhalter).
@export var panel_scene: PackedScene = null
## Eine Szene, die das ganze Fenster füllt (die Boss-Arena). Der Navigationsknopf öffnet sie, statt
## ein Panel zu zeigen; ihre Wurzel ist ein `FullscreenFeature`, das mit `exit_requested` (Esc)
## um das Schließen bittet. Nie zusammen mit `panel_scene`. Leer = kein Vollbild.
@export var fullscreen_scene: PackedScene = null

@export_group("Seitenleiste")
## Die Gruppe, unter der der Eintrag steht.
@export var nav_group: NavGroup = NavGroup.COMBAT
## Das Symbol vor der Beschriftung (Lucide, weiß; das Theme färbt es ein).
@export var icon: Texture2D = null

@export_group("Ton")
## Das Ereignis, das beim Klick auf den Navigationsknopf erklingt.
@export var select_sound: SoundEvent.Id = SoundEvent.Id.UI_CONFIRM
## Das Ambiente, das spielt, solange das Panel offen ist. Wirkt nur für ein Panel, nicht für eine
## Vollbild-Szene (die setzt ihr Ambiente selbst).
@export var ambience_scene: AmbienceScene.Id = AmbienceScene.Id.WORKSHOP


## Hat das Feature schon etwas (ein Panel oder eine Vollbild-Szene)?
func is_built() -> bool:
	return panel_scene != null or fullscreen_scene != null


## Öffnet der Navigationsknopf eine Vollbild-Szene, statt ein Panel zu zeigen?
func opens_fullscreen_scene() -> bool:
	return fullscreen_scene != null
