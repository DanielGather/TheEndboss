@abstract class_name SettingsRepository
extends RefCounted
## Schnittstelle zu den kleinen Einstellungen außerhalb des Spielstands (neu, für die Patchnotes;
## Regel 3: der Rest des Spiels kennt nur diese Schnittstelle, nie `ConfigFile` oder `user://`).
## Bewusst nicht im Spielstand: Die gesehene Version gehört dem Gerät, nicht dem Charakter, und ein
## Zurücksetzen des Fortschritts soll sie nicht berühren. Ein Test bekommt eine Fälschung dahinter
## oder schreibt in ein Temp-Verzeichnis.
##
## Dazu kommen die Lautstärken (`AudioSettings`, PRD Sound-System 2.6), die UI-Größe
## (`UiSettings`, PRD UI-Überarbeitung 3) und Sichtbarkeit und Lage des Damage-Meters
## (`DamageMeterSettings`, PRD Damage-Meter A5): Auch sie gehören dem Gerät.
##
## Alle Funktionen werfen nie: Ein Fehler beim Schreiben ist ein `Outcome.failure()`, ein Fehler
## beim Lesen heißt "keine Version".

## Die Version, deren Patchnotes der Spieler zuletzt gesehen hat. Leer = noch keine (erster Start,
## fehlende oder unlesbare Datei).
@abstract func load_last_seen_version() -> String

## Merkt diese Version als zuletzt gesehen. Fehlschlag: SETTINGS_WRITE_FAILED.
@abstract func save_last_seen_version(version: String) -> Outcome

## Die gespeicherten Lautstärken. null = noch keine gespeichert (erster Start, fehlende Datei): Dann
## gelten die Standardwerte aus der `AudioConfig`. Einzelne fehlende oder unlesbare Werte werden zu
## den Werten aus `fallback` (die Standardwerte), kein Absturz.
@abstract func load_audio_settings(fallback: AudioSettings) -> AudioSettings

## Merkt die Lautstärken. Fehlschlag: SETTINGS_WRITE_FAILED.
@abstract func save_audio_settings(settings: AudioSettings) -> Outcome

## Wie sich Fenster von Taschen und Stationen öffnen (PRD Inventar 3.4). Fehlt der Wert oder ist er
## unlesbar, gilt `fallback`.
@abstract func load_window_open_mode(fallback: WindowOpenMode.Mode) -> WindowOpenMode.Mode

## Merkt die Öffnen-Art. Fehlschlag: SETTINGS_WRITE_FAILED.
@abstract func save_window_open_mode(mode: WindowOpenMode.Mode) -> Outcome

## Die gespeicherte UI-Größe. null = noch keine gespeichert (erster Start, fehlende Datei):
## Dann gilt der Standard der `config`. Ein unlesbarer Wert wird zum Standard der `config`, kein
## Absturz.
@abstract func load_ui_settings(config: InterfaceConfig) -> UiSettings

## Merkt die UI-Größe. Fehlschlag: SETTINGS_WRITE_FAILED.
@abstract func save_ui_settings(settings: UiSettings) -> Outcome

## Sichtbarkeit und Lage des Damage-Meters. null = noch keine gespeichert (erster Start, alte Datei
## ohne diese Werte): Dann gilt der Standard der `config`. Ein fehlender oder unlesbarer Wert wird
## zum Standard der `config`, kein Absturz.
@abstract func load_damage_meter_settings(config: DamageMeterConfig) -> DamageMeterSettings

## Merkt Sichtbarkeit und Lage des Damage-Meters. Fehlschlag: SETTINGS_WRITE_FAILED.
@abstract func save_damage_meter_settings(settings: DamageMeterSettings) -> Outcome
