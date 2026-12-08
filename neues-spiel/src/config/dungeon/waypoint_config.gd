class_name WaypointConfig
extends Resource
## Die Wegmarken eines Dungeon-Laufs (PRD Karten, Builds und Entwicklungen 10): auf welchen Leveln
## sie kommen, wie viele Optionen sie zeigen, alle Optionen mit ihren Meilensteinen und die
## Füll-Option. Dazu die Zeitlupe vor dem Fenster und seine Farbe (Regel 8, Regel 14).

@export_group("Ablauf")
## Die Wegmarken in aufsteigender Reihenfolge der Level (Startwerte 10, 20, 30, 40, 50).
@export var stages: Array[WaypointStageDef] = []
## So viele Optionen zeigt eine Wegmarke (mindestens 1). Beispiel: 3.
@export var choice_count: int = 3

@export_group("Optionen")
## Alle Pfade, Schlüsselsteine und Pakte.
@export var options: Array[WaypointOption] = []
## Füllt auf, wenn weniger Optionen passen als `choice_count` (Vielseitigkeit).
@export var filler: WaypointOption

@export_group("Pfade")
## Faktor auf die Resonanz der Tags des gewählten Pfads (mindestens 1). Beispiel: 2.
@export var path_resonance_factor: float = 2.0

@export_group("Zeitlupe")
## So lange läuft die Welt verlangsamt, bevor das Fenster sie anhält, in Millisekunden der Welt
## (ab 0). Beispiel: 600.
@export var slow_motion_ms: float = 600.0
## So schnell läuft die Welt in der Zeitlupe (über 0 bis 1). Beispiel: 0,25.
@export var slow_motion_scale: float = 0.25

@export_group("Aussehen")
## Akzentfarbe des Wegmarken-Fensters (Rahmen, Titel; Regel 14).
@export var accent_color: Color = Color(0.9, 0.72, 0.32)


## Die Wegmarke auf diesem Level, oder `null`.
func get_stage(level: int) -> WaypointStageDef:
	for stage in stages:
		if stage.level == level:
			return stage
	return null


## Alle Optionen samt der Füll-Option.
func get_all_options() -> Array[WaypointOption]:
	var all_options: Array[WaypointOption] = options.duplicate()
	if filler != null:
		all_options.append(filler)
	return all_options


func validate() -> Array[String]:
	var problems: Array[String] = []
	if choice_count < 1:
		problems.append("choice_count muss mindestens 1 sein (ist %d)." % choice_count)
	if path_resonance_factor < 1.0:
		problems.append("path_resonance_factor muss mindestens 1 sein.")
	if slow_motion_ms < 0.0:
		problems.append("slow_motion_ms darf nicht negativ sein.")
	if slow_motion_scale <= 0.0 or slow_motion_scale > 1.0:
		problems.append("slow_motion_scale muss über 0 und höchstens 1 sein.")
	var previous_level := 0
	for stage_index in stages.size():
		var stage := stages[stage_index]
		if stage == null:
			problems.append("stages[%d] fehlt." % stage_index)
			continue
		if stage.level <= previous_level:
			problems.append("stages: Die Level steigen (stages[%d])." % stage_index)
		previous_level = stage.level
		for stage_problem in stage.validate():
			problems.append("stages[%d]: %s" % [stage_index, stage_problem])
	if filler == null:
		problems.append("filler fehlt.")
	elif filler.waypoint_kind != WaypointOption.Kind.FILLER:
		problems.append("filler hat die Art FILLER.")
	var seen_ids: Dictionary[String, bool] = {}
	for option in get_all_options():
		if option == null:
			problems.append("options: ein Eintrag fehlt.")
			continue
		if seen_ids.has(option.id):
			problems.append("options: die ID %s gibt es doppelt." % option.id)
		seen_ids[option.id] = true
		for option_problem in option.validate():
			problems.append("%s: %s" % [option.id, option_problem])
	return problems
