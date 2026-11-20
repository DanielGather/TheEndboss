@abstract class_name DungeonEndCondition
extends Resource
## Basis der Endbedingungen eines Dungeon-Laufs (`DungeonEndCondition` in waveTypes.ts in TheIdle,
## dort eine Union aus `survivalTimer`, `playerDeath` und `defeatAllEnemies` mit `type`-Text und
## `checkEndCondition` in DungeonWorld.ts). Jede Art ist eine eigene Klasse mit ihren Pflichtfeldern
## (Regel 4), die Frage "ist der Lauf zu Ende?" eine Methode statt eines Vergleichs des Typ-Texts.
## Der Tod der Figur beendet jeden Lauf, das entscheidet der Lauf selbst.

## Ist die Bedingung erfüllt? `elapsed_seconds` ist die Laufzeit, `alive_enemy_count` die Zahl der
## lebenden Gegner und `boss_killed`, ob der Boss des Dungeons besiegt ist (jeweils des
## Lauf-Zustands, die Config liest nichts selbst).
@abstract
func is_met(elapsed_seconds: float, alive_enemy_count: int, boss_killed: bool = false) -> bool


## Wann der Lauf planmäßig endet, in Sekunden Laufzeit (für den Schatz-Goblin: keine Prüfung kurz
## vor dem Ende). `INF` = ohne festes Ende (Tod der Figur, Boss).
func get_planned_end_sec() -> float:
	return INF


## Die Bedingung als Satz für die Info-Box, aus den Vorlagen der Texte.
@abstract func describe(texts: DungeonInfoUiConfig) -> String

## Prüft sich selbst (Regel 8). Leere Liste = gültig.
@abstract func validate() -> Array[String]


## Meldungen, wenn die Bedingung nicht zu den Wellen passt. Die meisten Arten haben keine
## Voraussetzung an die Wellen (leer); `DefeatAllEnemiesEndCondition` überschreibt es.
func find_wave_problems(_waves: Array[DungeonWaveDef]) -> Array[String]:
	var no_problems: Array[String] = []
	return no_problems
