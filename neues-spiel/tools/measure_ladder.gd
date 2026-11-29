extends SceneTree
## Misst die Balancing-Leiter als Tabelle (PRD Stäbe/Runen/Passivbaum 9.4, Schritt 1 und 4): je
## Referenzfigur Stärke und Aufteilung nach Quelle (`LadderRow`), dazu je Dungeon- und Boss-Stufe
## die Erfolgsquote aus simulierten Durchläufen mit festen Seeds (`SimulationColumn`). Dieselben
## Rechnungen wie die Dev-Fenster, nur als Text, damit sich Vorher und Nachher vergleichen lassen.
##
##   godot --headless --path . -s res://tools/measure_ladder.gd -- [Boss-Läufe] [Dungeon-Läufe]
##
##   Boss-Läufe     Kämpfe je Zelle (Standard: `runs_per_cell` der Simulation).
##   Dungeon-Läufe  Läufe je Zelle (Standard: `dungeon_runs_per_cell`). 0 = Simulation auslassen.
##
## Ausgabe: zwei Markdown-Tabellen. Gleiche Config, gleiche Zahlen. „Stärke“ ist die der Leiter
## (Boss-Kampf, ohne Talente), „mit Talenten“ die des Dungeons.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const PERCENT: float = 100.0


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var content := load(GAME_CONTENT_PATH) as GameContent
	var boss_runs := int(arguments[0]) if arguments.size() > 0 else content.simulation.runs_per_cell
	var dungeon_runs := (
		int(arguments[1]) if arguments.size() > 1 else content.simulation.dungeon_runs_per_cell
	)
	_print_power_table(content)
	if dungeon_runs > 0:
		_print_simulation_table(content, boss_runs, dungeon_runs)
	quit()


func _print_power_table(content: GameContent) -> void:
	print(
		(
			"| Figur | Stärke | mit Talenten | DPS | EHP | Grundwerte | Ausrüstung | Passivbaum | "
			+ "Talente | Stab und Runen |"
		)
	)
	print("|---|---|---|---|---|---|---|---|---|---|")
	for row in LadderRow.build_all(content):
		var measured := ReferenceCharacterCalc.compute_power(row.figure, content)
		print(
			(
				"| %s | %d | %d | %.2f | %.0f | %s | %s | %s | %s | %s |"
				% [
					row.figure.display_name,
					roundi(row.power),
					roundi(measured.power),
					measured.dps,
					measured.ehp,
					_share(row.breakdown, PowerBreakdown.Source.BASE),
					_share(row.breakdown, PowerBreakdown.Source.GEAR),
					_share(row.breakdown, PowerBreakdown.Source.PASSIVE_TREE),
					_share(row.breakdown, PowerBreakdown.Source.TALENTS),
					_share(row.breakdown, PowerBreakdown.Source.STAFF_RUNES),
				]
			)
		)
	print("")


func _print_simulation_table(content: GameContent, boss_runs: int, dungeon_runs: int) -> void:
	var columns := SimulationColumn.build_all(content)
	var header := "| Figur |"
	var divider := "|---|"
	for column in columns:
		header += " %s |" % column.display_name
		divider += "---|"
	print(header)
	print(divider)
	var figures := content.balancing.reference_characters
	var cells: Array[SimulationBatch.Cell] = []
	for row in figures.size():
		var fighter := SimulatedFighter.from_figure(figures[row], content)
		for column_index in columns.size():
			var column := columns[column_index]
			var is_boss := column.kind == SimulationColumn.Kind.BOSS
			cells.append(
				SimulationBatch.Cell.create(
					row, column_index, column, fighter, boss_runs if is_boss else dungeon_runs
				)
			)
	# Die Kerne teilen sich die Durchläufe; jeder hat seinen Seed, die Reihenfolge ist egal.
	var batch := SimulationBatch.start(content, cells)
	batch.wait()
	for row in figures.size():
		var line := "| %s |" % figures[row].display_name
		for column_index in columns.size():
			var cell := cells[row * columns.size() + column_index]
			var is_boss := cell.column.kind == SimulationColumn.Kind.BOSS
			line += " %s |" % _format_cell(SimulationSummary.from_results(cell.results), is_boss)
		print(line)
	print("")


## Boss: Erfolgsquote, Median der Kampfdauer, Restleben bei Sieg. Dungeon: Erfolgsquote und die
## erreichte Zeit bei Niederlage.
func _format_cell(summary: SimulationSummary, is_boss: bool) -> String:
	if summary.run_count == 0:
		return "–"
	var rate := roundi(summary.success_rate * PERCENT)
	if is_boss:
		return (
			"%d %% · %d s · %d %%"
			% [
				rate,
				roundi(summary.median_fight_time_s),
				roundi(summary.median_remaining_hp_at_victory * PERCENT)
			]
		)
	if summary.success_rate >= 1.0:
		return "%d %%" % rate
	return "%d %% (%d s)" % [rate, roundi(summary.median_time_at_defeat_s)]


func _share(breakdown: PowerBreakdown, source: PowerBreakdown.Source) -> String:
	return ("%.1f %%" % (breakdown.get_share(source) * PERCENT)).replace(".", ",")
