class_name ArchivistTimelineConfig
extends Resource
## Der Ablauf des Archivars nach Kampfzeit (PRD Boss4_Archivar, Abschnitte 2 und 5.12), gemessen
## in Boss-Zeit. Die Sprungziele der Debug-Tasten rechnen sich daraus.

@export_group("Phasen")
## Dauer von Phase 1 in Sekunden.
@export var opening_s: float = 120.0
## Zeitlimit der Siegel (Zwischenphase 1) in Sekunden.
@export var seals_limit_s: float = 40.0
## Dauer von Phase 2 in Sekunden.
@export var decay_s: float = 120.0
## Dauer des Flucht-Korridors in Sekunden.
@export var corridor_s: float = 25.0
## Zeitlimit des Labyrinths in Sekunden.
@export var maze_limit_s: float = 25.0

@export_group("Wut")
## Kampfzeit in Sekunden, bei der die Wut tötet.
@export var enrage_at_s: float = 480.0
## So viele Sekunden vor der Wut kommt die Ansage.
@export var enrage_warning_s: float = 10.0

@export_group("Takt")
## Mindestabstand zwischen zwei großen Mechaniken in Sekunden.
@export var min_gap_between_big_mechanics_s: float = 5.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("opening_s", opening_s))
	problems.append_array(ConfigChecks.find_positive_problems("seals_limit_s", seals_limit_s))
	problems.append_array(ConfigChecks.find_positive_problems("decay_s", decay_s))
	problems.append_array(ConfigChecks.find_positive_problems("corridor_s", corridor_s))
	problems.append_array(ConfigChecks.find_positive_problems("maze_limit_s", maze_limit_s))
	problems.append_array(ConfigChecks.find_positive_problems("enrage_at_s", enrage_at_s))
	problems.append_array(ConfigChecks.find_positive_problems("enrage_warning_s", enrage_warning_s))
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"min_gap_between_big_mechanics_s", min_gap_between_big_mechanics_s
		)
	)
	if enrage_at_s - enrage_warning_s <= get_phase_start_s(ArchivistPhase.Phase.DARKNESS):
		problems.append("enrage_at_s lässt keine Zeit für Phase 3 (ist %s)." % enrage_at_s)
	return problems


## Wie lange eine Phase höchstens dauert, in Sekunden; die letzte bis zur Wut.
func get_phase_duration_s(phase: ArchivistPhase.Phase) -> float:
	match phase:
		ArchivistPhase.Phase.OPENING:
			return opening_s
		ArchivistPhase.Phase.SEALS:
			return seals_limit_s
		ArchivistPhase.Phase.DECAY:
			return decay_s
		ArchivistPhase.Phase.ESCAPE_CORRIDOR:
			return corridor_s
		ArchivistPhase.Phase.ESCAPE_MAZE:
			return maze_limit_s
	return enrage_at_s - get_phase_start_s(ArchivistPhase.Phase.DARKNESS)


## Die späteste Kampfzeit, bei der eine Phase beginnt, in Sekunden.
func get_phase_start_s(phase: ArchivistPhase.Phase) -> float:
	var start_s := 0.0
	for earlier in int(phase):
		start_s += get_phase_duration_s(earlier as ArchivistPhase.Phase)
	return start_s


## Die Kampfzeit am Anfang eines Abschnitts der Sprungliste, in Sekunden.
func get_section_start_s(section: ArchivistSection.Section) -> float:
	if section == ArchivistSection.Section.ENRAGE_TEST:
		return enrage_at_s - enrage_warning_s
	return get_phase_start_s(ArchivistSection.get_phase(section))
