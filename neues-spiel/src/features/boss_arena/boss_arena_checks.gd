class_name BossArenaChecks
extends RefCounted
## Die Prüfungen beim Start eines Boss-Kampfs, aus `BossArena` ausgelagert, damit die Arena Platz
## behält: Lässt sich die Feuerwand des Warlock mit Blink überspringen (PRD Warlock-Mechaniken,
## Abschnitt 3; eine Warnung), und kann die Figur ohne Ausrüstung jeder Mechanik des Bosses
## ausweichen (PRD Seelenhirte, Abschnitt 12; ein Fehler mit Code). Der Kampf läuft in beiden
## Fällen.


## Prüft diesen Boss; `blink_distance` und `player_radius` für die Feuerwand, `baseline` für die
## Schaffbarkeit. Ohne Boss geschieht nichts.
static func run(
	boss: BossCharacter, blink_distance: float, player_radius: float, baseline: PlayerBaseline
) -> void:
	if boss == null:
		return
	if boss is WarlockBoss:
		var wall_config := (boss as WarlockBoss).gameplay_config.sweep_wall
		var problem := wall_config.get_blink_problem(blink_distance, player_radius)
		if problem != "":
			push_warning(problem)
	for problem in boss.find_feasibility_problems(baseline):
		push_error("%s: %s" % [ErrorCodes.BOSS_NOT_FEASIBLE, problem])
