@abstract class_name SettingsRepository
extends RefCounted
## Schnittstelle zu den kleinen Einstellungen außerhalb des Spielstands (neu, für die Patchnotes;
## Regel 3: der Rest des Spiels kennt nur diese Schnittstelle, nie `ConfigFile` oder `user://`).
## Bewusst nicht im Spielstand: Die gesehene Version gehört dem Gerät, nicht dem Charakter, und ein
## Zurücksetzen des Fortschritts soll sie nicht berühren. Ein Test bekommt eine Fälschung dahinter
## oder schreibt in ein Temp-Verzeichnis.
##
## Beide Funktionen werfen nie: Ein Fehler beim Schreiben ist ein `Outcome.failure()`, ein Fehler
## beim Lesen heißt "keine Version".

## Die Version, deren Patchnotes der Spieler zuletzt gesehen hat. Leer = noch keine (erster Start,
## fehlende oder unlesbare Datei).
@abstract func load_last_seen_version() -> String

## Merkt diese Version als zuletzt gesehen. Fehlschlag: SETTINGS_WRITE_FAILED.
@abstract func save_last_seen_version(version: String) -> Outcome
