class_name AmbienceScene
extends RefCounted
## Die Bildschirme mit eigenem Ambiente-Loop. `NONE` blendet das Ambiente aus.

enum Id {
	NONE,
	WORKSHOP,
	JEWELER,
	DUNGEON,
	BOSS_WARLOCK,
	BOSS_DEATHKNIGHT,
}


## Name des Enum-Werts (z. B. "DUNGEON") für Meldungen.
static func get_key_name(scene: Id) -> String:
	return Id.keys()[scene]
