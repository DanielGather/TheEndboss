extends SceneTree
## Misst, was Runen und Stabeigenschaften am Schaden pro Sekunde ändern (PRD
## Stäbe/Runen/Passivbaum 9.2): je Rune und Stufe und je Stabeigenschaft dieselbe Figur mit und
## ohne sie, mit denselben Seeds, im Boss-Kampf und im Dungeon-Lauf. Das Mittel der beiden
## Verhältnisse ist der Faktor für `power_dps_factor_by_level` bzw. `power_dps_factor`.
##
##   godot --headless --path . -s res://tools/measure_runes.gd -- [Boss] [Dungeon] [Filter]
##
##   Boss     Kämpfe je Messung (Standard 200).
##   Dungeon  Läufe je Messung (Standard 10). 0 = nur der Boss-Kampf.
##   Filter   Nur Messungen, deren Name diesen Text enthält (z. B. "pierce" oder "Salve").
##
## Die Figur ist die Referenzfigur `FIGURE_NAME` mit dem Lehrlingsstab (ohne Eigenschaft) und so
## viel Leben, dass sie nie stirbt; im Dungeon wählt sie keine Level-up-Karten (das Kartenglück
## würde die Rune überdecken). Gemessen wird gegen `BOSS_ID` und in `DUNGEON_ID` auf Stufe 1. Die
## erste Zeile zeigt das Rauschen: dieselbe Figur, gerade gegen ungerade Seeds.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const FIGURE_NAME: String = "Deathknight-Gear"
const BOSS_ID: String = "warlock"
const DUNGEON_ID: String = "crypt"
const TIER: int = 1
const BASE_STAFF_ID: String = "novice_staff"
const DEFAULT_BOSS_RUNS: int = 200
const DEFAULT_DUNGEON_RUNS: int = 10
## Die Runen im Stab, mit denen eine Eigenschaft gemessen wird (Stufe 2), je Stab.
const TRAIT_RUNES: Dictionary[String, Array] = {
	"copper_staff": [&"heavy_ember"],
	"iron_staff_resonance": [&"heavy_ember", &"heavy_ember"],
	"iron_staff_volley": [&"heavy_ember", &"pierce"],
	"warlock_staff": [&"multi_projectile", &"heavy_ember"],
	"deathknight_staff": [&"multi_projectile", &"heavy_ember", &"rapid_fire"],
}
## Ganze Aufbauten aus drei Runen der höchsten Stufe (Filter "Aufbau"), gemessen gegen den leeren
## Stab: So zeigt sich, wie Runen zusammen wirken (ihre Schadens-Preise multiplizieren sich) und
## wie weit die Aufbauten auseinanderliegen (PRD 9.5). Im Stab `BUILD_STAFF_ID`, ohne
## Eigenschaft.
const BUILD_RUNES: Dictionary[String, Array] = {
	"Aufbau Horde": [&"pierce", &"multi_projectile", &"burst"],
	"Aufbau Einzelziel": [&"heavy_ember", &"rapid_fire", &"swift_projectiles"],
	"Aufbau Ring": [&"fire_ring", &"burst", &"pierce"],
	"Aufbau Fächer": [&"multi_projectile", &"heavy_ember", &"rapid_fire"],
	"Aufbau Durchschlag": [&"pierce", &"heavy_ember", &"swift_projectiles"],
	"Aufbau Explosion": [&"burst", &"heavy_ember", &"rapid_fire"],
}
const BUILD_STAFF_ID: String = "deathknight_staff"
## Ohne die Eigenschaft Resonanz steckt statt der zweiten gleichen Rune diese im Stab.
const RESONANCE_FALLBACK_RUNE: StringName = &"swift_projectiles"
const TRAIT_RUNE_LEVEL: int = 2
## So viel Leben hat die Messfigur: Sie stirbt nie, jeder Lauf geht über die volle Zeit, und nur der
## Schaden unterscheidet die beiden Messungen (sonst entscheidet, wie lange sie überlebt).
const MEASURE_HP: float = 1000000.0
## So lange läuft eine Dungeon-Messung in Sekunden. Ohne Karten räumt die Figur die Horde nicht ab,
## jede weitere Minute kostet ein Vielfaches an Rechenzeit.
const DUNGEON_SECONDS: float = 120.0

var _content: GameContent
var _boss_runs: int = DEFAULT_BOSS_RUNS
var _dungeon_runs: int = DEFAULT_DUNGEON_RUNS
var _filter: String = ""
## Name der Messung -> [Figur ohne, Figur mit].
var _pairs: Dictionary[String, Array] = {}


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	_content = load(GAME_CONTENT_PATH) as GameContent
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig
	_content.simulation.time_limit_s = DUNGEON_SECONDS
	if arguments.size() > 0:
		_boss_runs = int(arguments[0])
	if arguments.size() > 1:
		_dungeon_runs = int(arguments[1])
	if arguments.size() > 2:
		_filter = arguments[2]
	_collect_rune_pairs()
	_collect_trait_pairs()
	_collect_build_pairs()
	_measure()
	quit()


func _find_figure() -> ReferenceCharacterDef:
	for figure in _content.balancing.reference_characters:
		if figure.display_name == FIGURE_NAME:
			return figure
	return null


## Die Figur mit diesem Stab und diesen Runen (Kennung, Stufe).
func _fighter(staff_id: String, runes: Array) -> SimulatedFighter:
	var figure := _find_figure().duplicate() as ReferenceCharacterDef
	figure.staff_item_id = staff_id
	figure.support_runes = [] as Array[ReferenceRuneDef]
	for rune: Array in runes:
		var rune_def := ReferenceRuneDef.new()
		rune_def.rune_id = rune[0]
		rune_def.level = rune[1]
		figure.support_runes.append(rune_def)
	var fighter := SimulatedFighter.from_figure(figure, _content)
	fighter.final_stats.max_hp.total = MEASURE_HP
	fighter.takes_cards = false
	return fighter


func _add_pair(pair_name: String, without: SimulatedFighter, with: SimulatedFighter) -> void:
	if _filter.is_empty() or pair_name.containsn(_filter):
		_pairs[pair_name] = [without, with]


func _collect_rune_pairs() -> void:
	var plain := _fighter(BASE_STAFF_ID, [])
	for rune in _content.runes.support_runes:
		for level in range(1, _content.runes.config.max_level + 1):
			_add_pair(
				"%s %d" % [rune.id, level], plain, _fighter(BASE_STAFF_ID, [[rune.id, level]])
			)


## Je Stab mit Eigenschaft: dieselben Runen einmal mit und einmal ohne die Eigenschaft. Für die
## Messung ohne wird die Eigenschaft der geladenen Resource kurz ausgehängt.
func _collect_trait_pairs() -> void:
	for staff_id in TRAIT_RUNES:
		var staff := _content.get_item(staff_id) as StaffItemDef
		if staff == null or staff.staff_trait == null:
			continue
		var runes: Array = []
		for rune_id: StringName in TRAIT_RUNES[staff_id]:
			runes.append([rune_id, TRAIT_RUNE_LEVEL])
		var with := _fighter(staff_id, runes)
		var staff_trait := staff.staff_trait
		staff.staff_trait = null
		var plain_runes := runes.duplicate(true)
		if staff_id == "iron_staff_resonance":
			plain_runes[1] = [RESONANCE_FALLBACK_RUNE, TRAIT_RUNE_LEVEL]
		var without := _fighter(staff_id, plain_runes)
		staff.staff_trait = staff_trait
		_add_pair("Eigenschaft %s" % staff_trait.display_name, without, with)


## Rechnet Figur für Figur (jede nur einmal: die Figur ohne Rune gehört zu jeder Runen-Messung) und
## druckt eine Messung, sobald beide Figuren fertig sind.
## Je Aufbau: drei Runen der höchsten Stufe gegen den leeren Stab, beide ohne Eigenschaft.
func _collect_build_pairs() -> void:
	var staff := _content.get_item(BUILD_STAFF_ID) as StaffItemDef
	var staff_trait := staff.staff_trait
	staff.staff_trait = null
	var plain := _fighter(BUILD_STAFF_ID, [])
	for build_name in BUILD_RUNES:
		var runes: Array = []
		for rune_id: StringName in BUILD_RUNES[build_name]:
			runes.append([rune_id, _content.runes.config.max_level])
		_add_pair(build_name, plain, _fighter(BUILD_STAFF_ID, runes))
	staff.staff_trait = staff_trait
	# Dieselben Aufbauten mit der Eigenschaft des Stabs (Blutpakt: ohne Preise), gegen denselben
	# leeren Stab. Das Leben, das der Blutpakt kostet, zeigt diese Messung nicht (die Figur ist
	# unverwundbar); es steht als Faktor auf das Leben in der Stärke.
	for build_name in BUILD_RUNES:
		var runes: Array = []
		for rune_id: StringName in BUILD_RUNES[build_name]:
			runes.append([rune_id, _content.runes.config.max_level])
		_add_pair(
			"%s %s" % [staff_trait.display_name, build_name], plain, _fighter(BUILD_STAFF_ID, runes)
		)


func _measure() -> void:
	var boss_column := SimulationColumn.create(SimulationColumn.Kind.BOSS, BOSS_ID, TIER, BOSS_ID)
	var dungeon_column := SimulationColumn.create(
		SimulationColumn.Kind.DUNGEON, DUNGEON_ID, TIER, DUNGEON_ID
	)
	print("| Messung | Boss | Dungeon | Mittel |")
	print("|---|---|---|---|")
	var done: Dictionary[SimulatedFighter, Array] = {}
	var printed: Dictionary[String, bool] = {}
	var build_strengths: Array[float] = []
	for pair_name in _pairs:
		for fighter: SimulatedFighter in _pairs[pair_name]:
			if done.has(fighter):
				continue
			var cells: Array[SimulationBatch.Cell] = [
				SimulationBatch.Cell.create(0, 0, boss_column, fighter, _boss_runs),
				SimulationBatch.Cell.create(0, 1, dungeon_column, fighter, _dungeon_runs),
			]
			SimulationBatch.start(_content, cells).wait()
			if done.is_empty():
				print(
					(
						"| Rauschen (gerade gegen ungerade Seeds) | %s | %s | |"
						% _noise(cells[0], cells[1])
					)
				)
			done[fighter] = cells
		if printed.has(pair_name):
			continue
		printed[pair_name] = true
		var without: Array = done[_pairs[pair_name][0]]
		var with: Array = done[_pairs[pair_name][1]]
		var boss := _ratio(with[0], without[0])
		var dungeon := _ratio(with[1], without[1])
		var mean := boss if _dungeon_runs == 0 else (boss + dungeon) / 2.0
		print("| %s | %.3f | %.3f | %.3f |" % [pair_name, boss, dungeon, mean])
		if (BUILD_RUNES.has(pair_name) or pair_name.contains(" Aufbau ")) and _dungeon_runs > 0:
			build_strengths.append(dungeon)
	if build_strengths.is_empty():
		return
	print(
		(
			"Stärkster Aufbau im Dungeon: %.1f %% über dem Mittel (erlaubt: %.0f %%, %s)"
			% [
				_content.simulation.get_build_spread(build_strengths) * 100.0,
				_content.simulation.rune_build_max_above_mean * 100.0,
				(
					"eingehalten"
					if _content.simulation.is_build_spread_allowed(build_strengths)
					else "ÜBERSCHRITTEN"
				),
			]
		)
	)


func _ratio(with: SimulationBatch.Cell, without: SimulationBatch.Cell) -> float:
	var base := SimulationSummary.from_results(without.results).damage_per_second
	if base <= 0.0:
		return 0.0
	return SimulationSummary.from_results(with.results).damage_per_second / base


## Dieselbe Figur gegen sich selbst: die Hälfte der Seeds gegen die andere.
func _noise(boss_cell: SimulationBatch.Cell, dungeon_cell: SimulationBatch.Cell) -> Array:
	var texts: Array = []
	for cell: SimulationBatch.Cell in [boss_cell, dungeon_cell]:
		var even: Array[SimulationRunResult] = []
		var odd: Array[SimulationRunResult] = []
		for index in cell.results.size():
			(even if index % 2 == 0 else odd).append(cell.results[index])
		var odd_dps := SimulationSummary.from_results(odd).damage_per_second
		if odd_dps <= 0.0:
			texts.append("–")
			continue
		texts.append("%.3f" % (SimulationSummary.from_results(even).damage_per_second / odd_dps))
	return texts
