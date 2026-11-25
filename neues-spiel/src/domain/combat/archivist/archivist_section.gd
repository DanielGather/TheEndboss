class_name ArchivistSection
extends RefCounted
## Die Abschnitte der Sprungliste im Debug-Build (PRD Boss4_Archivar, Abschnitt 13.1) in ihrer
## Reihenfolge. Was noch nicht gebaut ist, steht hier mit seiner Etappe: Die Liste graut es aus, die
## Taste N überspringt es.

enum Section { OPENING, SEALS, DECAY, CORRIDOR, MAZE, DARKNESS, ENRAGE_TEST }

## In welcher Etappe ein noch fehlender Abschnitt kommt.
const COMING_IN_STAGE: Dictionary[Section, int] = {
	Section.SEALS: 4,
	Section.CORRIDOR: 6,
	Section.MAZE: 6,
}


static func is_built(section: Section) -> bool:
	return not COMING_IN_STAGE.has(section)


## Die Phase, die in diesem Abschnitt läuft.
static func get_phase(section: Section) -> ArchivistPhase.Phase:
	if section == Section.ENRAGE_TEST:
		return ArchivistPhase.Phase.DARKNESS
	return int(section) as ArchivistPhase.Phase


## Der nächste gebaute Abschnitt, nach dem letzten wieder der erste.
static func get_next_built(section: Section) -> Section:
	var count := Section.size()
	for step in range(1, count + 1):
		var candidate := ((int(section) + step) % count) as Section
		if is_built(candidate):
			return candidate
	return section


## Steht die Figur nach dem Sprung am Startpunkt? Beim Wut-Test bleibt sie, wo sie ist.
static func moves_player(section: Section) -> bool:
	return section != Section.ENRAGE_TEST
