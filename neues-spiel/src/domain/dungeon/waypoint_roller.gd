class_name WaypointRoller
extends RefCounted
## Welche Wegmarke fällig ist und welche Optionen sie zeigt (PRD Karten, Builds und Entwicklungen
## 10.1): nur freigeschaltete Optionen ihrer Art, die zum Build passen (wirksame Tags) und die noch
## nicht gewählt sind; ein Pakt mit Folgeschritt nur, wenn es etwas zu wählen gibt. Sind es weniger
## als Plätze, füllt Vielseitigkeit auf. Reine Funktionen; der Zufall kommt als Parameter.


## Die erste noch nicht angebotene Wegmarke bis zu diesem Level, oder `null`. „Bis“, nicht „genau“:
## Springt der Lauf über ein Level (Start-Level-ups, Dev-Schalter), kommt die Wegmarke trotzdem.
static func find_due_stage(
	config: WaypointConfig, state: RunUpgradeState, level: int
) -> WaypointStageDef:
	if config == null:
		return null
	for stage in config.stages:
		if stage.level <= level and not state.waypoints.is_offered(stage.level):
			return stage
	return null


## Die Optionen der Wegmarke: höchstens `choice_count` zufällig aus den passenden, dann
## Vielseitigkeit, wenn noch ein Platz frei ist.
static func roll(
	stage: WaypointStageDef,
	config: WaypointConfig,
	state: RunUpgradeState,
	context: WaypointContext,
	rng: RandomNumberGenerator
) -> Array[WaypointOption]:
	var candidates: Array[WaypointOption] = []
	for option in config.options:
		if is_available(option, stage.kind, state, context):
			candidates.append(option)
	var choices: Array[WaypointOption] = []
	while not candidates.is_empty() and choices.size() < config.choice_count:
		choices.append(candidates.pop_at(rng.randi_range(0, candidates.size() - 1)))
	if choices.size() < config.choice_count and config.filler != null:
		choices.append(config.filler)
	return choices


## Kann diese Option bei einer Wegmarke dieser Art erscheinen?
static func is_available(
	option: WaypointOption,
	kind: WaypointOption.Kind,
	state: RunUpgradeState,
	context: WaypointContext
) -> bool:
	return (
		option.waypoint_kind == kind
		and context.is_unlocked(option.id)
		and not (option.needs_free_crit_rule and context.has_crit_rule)
		and not state.waypoints.has_picked(option.id)
		and UpgradeRoller.fits_build(option, state.build)
		and WaypointPacts.has_choice(option, state, context)
	)
