extends SceneTree
## Rechnet aus, wie viele Runen ein Dungeon-Lauf bringt (PRD Stäbe/Runen/Passivbaum 9.5): Die
## Simulation zählt die getöteten Elites je Lauf, daraus würfelt das Werkzeug mit den echten Regeln
## Truhen (`ChestRoller`, mit Grenze je Lauf und Pech-Ausgleich über die Läufe hinweg) und Runen
## (`RuneDrop`). Den Schatz-Goblin rechnet es mit seiner Chance je Lauf ein (ohne Pech-Ausgleich
## und ohne den sicheren ersten Goblin) und nimmt an, dass er erlegt wird.
##
##   godot --headless --path . -s res://tools/measure_rune_supply.gd -- [Läufe] [Würfel-Runden]
##
## Ausgabe: eine Markdown-Tabelle je Dungeon-Stufe.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const DUNGEON_ID: String = "crypt"
## Welche Referenzfigur welche Stufe läuft.
const FIGURE_BY_TIER: Dictionary[int, String] = {
	1: "Normales Gear", 2: "Mittleres Gear", 3: "Deathknight-Gear", 4: "Endgear"
}
const FIRST_SEED: int = 1


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var run_count := int(arguments[0]) if arguments.size() > 0 else 10
	var roll_rounds := int(arguments[1]) if arguments.size() > 1 else 2000
	var content := load(GAME_CONTENT_PATH) as GameContent
	print("| Stufe | Figur | Geschafft | Elites je Lauf | Truhen je Lauf | Runen je Lauf |")
	print("|---|---|---|---|---|---|")
	for tier in FIGURE_BY_TIER:
		_measure_tier(content, tier, run_count, roll_rounds)
	quit()


func _measure_tier(content: GameContent, tier: int, run_count: int, roll_rounds: int) -> void:
	var figure := content.balancing.get_reference_character(FIGURE_BY_TIER[tier])
	var fighter := SimulatedFighter.from_figure(figure, content)
	var elite_kills: Array[int] = []
	var victories := 0
	for run_index in run_count:
		var result := DungeonSimulationRunner.run_dungeon(
			DUNGEON_ID, tier, fighter, content, FIRST_SEED + run_index
		)
		elite_kills.append(result.elite_kills)
		victories += 1 if result.is_victory else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = FIRST_SEED
	var pity := PityState.create(content.dungeon.pity_rules)
	var chests := 0
	var runes := 0
	for round_index in roll_rounds:
		for kills in elite_kills:
			var rolled := _roll_run(content, tier, kills, pity, rng)
			chests += rolled.x
			runes += rolled.y
	var total_runs := float(roll_rounds * run_count)
	var elite_sum := 0
	for kills in elite_kills:
		elite_sum += kills
	print(
		(
			"| %d | %s | %d von %d | %.1f | %.2f | %.3f |"
			% [
				tier,
				figure.display_name,
				victories,
				run_count,
				elite_sum / float(run_count),
				chests / total_runs,
				runes / total_runs,
			]
		)
	)


## Truhen (x) und Runen (y) eines Laufs mit so vielen getöteten Elites.
func _roll_run(
	content: GameContent, tier: int, elite_kills: int, pity: PityState, rng: RandomNumberGenerator
) -> Vector2i:
	var chest_config := content.dungeon.chests
	var chest_tiers: Array[ChestTier.Tier] = []
	for kill in elite_kills:
		if ChestRoller.rolls_elite_chest(chest_config, chest_tiers.size(), rng):
			chest_tiers.append(ChestRoller.roll_elite_tier(chest_config, tier, pity, rng))
	var goblin := content.dungeon.treasure_goblin
	if goblin != null and goblin.enabled and tier >= goblin.min_tier:
		if rng.randf() < _goblin_chance_per_run(content, goblin):
			chest_tiers.append(ChestRoller.roll_goblin_tier(chest_config, pity, rng))
	var runes := 0
	for chest_tier in chest_tiers:
		if not RuneDrop.roll_chest(chest_tier, content.runes, rng).is_empty():
			runes += 1
	return Vector2i(chest_tiers.size(), runes)


## Die Chance auf einen Goblin in einem Lauf: so viele Prüfungen, wie in die Laufzeit passen.
func _goblin_chance_per_run(content: GameContent, goblin: TreasureGoblinConfig) -> float:
	var timer := content.dungeon.get_dungeon(DUNGEON_ID).end_condition as SurvivalTimerEndCondition
	if timer == null:
		return 0.0
	var last_check_s := timer.duration_sec - goblin.no_spawn_last_s
	if last_check_s < goblin.first_check_s:
		return 0.0
	var checks := floori((last_check_s - goblin.first_check_s) / goblin.check_interval_s) + 1
	return 1.0 - pow(1.0 - goblin.spawn_chance, checks)
