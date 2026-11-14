class_name FullscreenFeature
extends Node2D
## Die Wurzel einer Szene, die das ganze Fenster füllt (die Boss-Arena, der Dungeon): Die
## Hauptszene öffnet sie über `FeatureEntry.fullscreen_scene`, blendet das Spiel-Layout aus und
## schließt sie, wenn sie um das Schließen bittet. Call down, signal up (Regel 10): Die Szene weiß
## nichts von der Hauptszene, sie meldet nur ihren Wunsch (Esc).

## Die Szene möchte geschlossen werden (Esc). Die Hauptszene schließt sie und zeigt das Spiel-Layout
## wieder.
signal exit_requested
## Die Szene möchte von vorn beginnen (der Knopf "Wiederholen" nach einem Kampf). Die Hauptszene
## ersetzt sie durch eine neue Instanz desselben Eintrags: So beginnt alles frisch, ohne dass die
## Szene sich Stück für Stück zurücksetzen muss.
signal restart_requested
## Die Szene möchte geschlossen werden und dieses Feature der Navigation zeigen (der Knopf "Zu den
## Talenten" nach einem neuen Rang).
signal feature_requested(feature: FeatureFlags.Feature)
## Die Szene möchte geschlossen werden und das Profil auf dem Reiter „Meilensteine“ zeigen („Zu den
## Meilensteinen“ am Ende eines Laufs oder Kampfs).
signal milestones_requested

## Das Ambiente, das spielt, solange die Szene offen ist (`NONE` = unverändert lassen). Die
## Hauptszene setzt es beim Öffnen und stellt beim Schließen das Ambiente des Panels wieder her.
@export var ambience_scene: AmbienceScene.Id = AmbienceScene.Id.NONE

## Ist diese Instanz ein Neustart ("Wiederholen")? Die Hauptszene setzt es vor dem Einhängen. Eine
## Szene mit einem Start-Bildschirm (der Dungeon) beginnt dann sofort, statt ihn noch einmal zu
## zeigen; die Boss-Arena beginnt ohnehin sofort.
var opened_as_restart: bool = false
