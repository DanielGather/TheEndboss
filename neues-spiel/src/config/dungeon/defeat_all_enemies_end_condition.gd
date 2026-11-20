class_name DefeatAllEnemiesEndCondition
extends DungeonEndCondition
## Der Lauf endet nicht nach fester Zeit, sondern erst, wenn nach dem Ende der letzten Welle (danach
## spawnt garantiert nichts mehr) kein Gegner mehr lebt (`defeatAllEnemies`, Daniel-Feature).

@export_group("Zeit")
## Ab wann in Sekunden nichts mehr spawnt: Ende der letzten Welle (10 Wellen à 30 s = 300). Ändert
## sich die Zahl oder Dauer der Wellen, muss dieser Wert mit. Referenz: `lastWaveEndsAtSec`.
@export var last_wave_ends_at_sec: float = 0.0


func is_met(elapsed_seconds: float, alive_enemy_count: int, _boss_killed: bool = false) -> bool:
	return elapsed_seconds >= last_wave_ends_at_sec and alive_enemy_count == 0


## "Danach spawnt garantiert nichts mehr" muss stimmen: Jede Welle endet spätestens bei
## `last_wave_ends_at_sec` (die Referenz verlässt sich darauf, dass jemand den Wert mitändert, wenn
## er Zahl oder Dauer der Wellen ändert), und keine Welle läuft "bis zum Dungeon-Ende".
func find_wave_problems(waves: Array[DungeonWaveDef]) -> Array[String]:
	var problems: Array[String] = []
	for wave_index in waves.size():
		var wave_end_sec := waves[wave_index].end_at_sec
		if not waves[wave_index].has_end():
			problems.append(
				"waves[%d] hat kein Ende: Mit dieser Bedingung muss jede Welle enden." % wave_index
			)
		elif wave_end_sec > last_wave_ends_at_sec:
			problems.append(
				(
					"waves[%d] endet bei %s s, nach last_wave_ends_at_sec (%s)."
					% [wave_index, wave_end_sec, last_wave_ends_at_sec]
				)
			)
	return problems


func get_planned_end_sec() -> float:
	return last_wave_ends_at_sec


func describe(texts: DungeonInfoUiConfig) -> String:
	return texts.end_defeat_all_text


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("last_wave_ends_at_sec", last_wave_ends_at_sec)
