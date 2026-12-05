class_name VoraciousSlots
extends RefCounted
## Die Plätze, die eine gefräßige Rune zusätzlich belegt (Zusatzbonus Gefräßig, PRD
## Barriere/Schwarzglut/Verderben 6.4): Das Stück steckt in einem Platz, die Plätze rechts daneben
## (`CorruptionBonusDef.get_slot_span`) bleiben ohne Eintrag und nehmen keine andere Rune. Reine
## Funktionen (Regel 5); im Spielstand steht nichts Zusätzliches. Gebändigt (`StaffRuneRules`,
## Gebändigte Glut) belegt sie nur ihren eigenen Platz.


## Wie viele Plätze diese Rune belegt (1 ohne Gefräßig, ohne Daten oder ohne Katalog).
static func get_span(
	socketed: SocketedRune,
	corrupted_runes: CorruptedRunes,
	catalog: RuneCatalog,
	staff_rune_rules: StaffRuneRules = null
) -> int:
	var bonus := StaffLoadout.find_bonus(socketed, corrupted_runes, catalog, staff_rune_rules)
	return bonus.get_slot_span() if bonus != null else 1


## Die belegten Plätze ohne eigenen Eintrag: belegter Platz -> Platz der gefräßigen Rune.
static func get_blocked_slots(
	rune_set: StaffRuneSet,
	corrupted_runes: CorruptedRunes,
	catalog: RuneCatalog,
	staff_rune_rules: StaffRuneRules = null
) -> Dictionary[int, int]:
	var blocked: Dictionary[int, int] = {}
	for slot_index in rune_set.get_occupied_slots():
		var span := get_span(
			rune_set.get_support(slot_index), corrupted_runes, catalog, staff_rune_rules
		)
		for offset in range(1, span):
			blocked[slot_index + offset] = slot_index
	return blocked
