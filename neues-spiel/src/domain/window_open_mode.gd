class_name WindowOpenMode
extends RefCounted
## Wie sich die Fenster von Taschen und Stationen öffnen (PRD Inventar 3.4): schwebend neben der
## Maus oder gestapelt in einer Seitenleiste. Eine Geräte-Einstellung (`SettingsRepository`), nicht
## Teil des Spielstands.

enum Mode {
	FLOATING,
	SIDEBAR,
}

const _KEYS: Dictionary[Mode, String] = {
	Mode.FLOATING: "floating",
	Mode.SIDEBAR: "sidebar",
}


## Der Schlüssel, unter dem die Einstellung gespeichert wird.
static func to_key(mode: Mode) -> String:
	return _KEYS[mode]


## Der Modus zu einem gespeicherten Schlüssel; unbekannt oder leer = `fallback`.
static func from_key(key: String, fallback: Mode) -> Mode:
	for mode: Mode in _KEYS:
		if _KEYS[mode] == key:
			return mode
	return fallback
