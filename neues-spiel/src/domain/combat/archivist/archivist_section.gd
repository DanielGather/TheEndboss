class_name ArchivistSection
extends RefCounted
## Die Abschnitte der Sprungliste im Debug-Build (PRD Boss4_Archivar, Abschnitt 13.1) in ihrer
## Reihenfolge.

enum Section { OPENING, SEALS, DECAY, CORRIDOR, MAZE, DARKNESS, ENRAGE_TEST }


## Die Phase, die in diesem Abschnitt läuft.
static func get_phase(section: Section) -> ArchivistPhase.Phase:
	if section == Section.ENRAGE_TEST:
		return ArchivistPhase.Phase.DARKNESS
	return int(section) as ArchivistPhase.Phase


## Der nächste Abschnitt, nach dem letzten wieder der erste.
static func get_next(section: Section) -> Section:
	return ((int(section) + 1) % Section.size()) as Section


## Steht die Figur nach dem Sprung am Startpunkt der Arena? Beim Wut-Test bleibt sie, wo sie ist;
## in Korridor und Labyrinth setzt sie der Archivar an deren Anfang.
static func moves_player(section: Section) -> bool:
	return section not in [Section.CORRIDOR, Section.MAZE, Section.ENRAGE_TEST]
