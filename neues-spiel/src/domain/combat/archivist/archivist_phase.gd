class_name ArchivistPhase
extends RefCounted
## Die Phasen des Archivars in ihrer Reihenfolge (PRD Boss4_Archivar, Abschnitt 2).

enum Phase {
	## Phase 1 „Das Archiv öffnet sich“.
	OPENING,
	## Zwischenphase 1 „Siegel“.
	SEALS,
	## Phase 2 „Zerfall“.
	DECAY,
	## Zwischenphase 2, Teil 1: der Korridor.
	ESCAPE_CORRIDOR,
	## Zwischenphase 2, Teil 2: das Labyrinth.
	ESCAPE_MAZE,
	## Phase 3 „Dunkelheit“.
	DARKNESS,
}


## Ist der Boss in dieser Phase immun (Zwischenphase)?
static func is_interphase(phase: Phase) -> bool:
	return phase == Phase.SEALS or phase == Phase.ESCAPE_CORRIDOR or phase == Phase.ESCAPE_MAZE
