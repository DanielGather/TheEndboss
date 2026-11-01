class_name WaveSpawnEntryDef
extends Resource
## Ein Spawn-Eintrag einer Welle (`DungeonWaveSpawnEntry` in waveTypes.ts in TheIdle): welcher
## Gegner, wie viele und in welchem Takt. Hier stellst du pro Welle ein, WELCHE Gegner und WIE
## VIELE davon kommen (PRD 6.2). Steht als Sub-Resource in einer `DungeonWaveDef`.

@export_group("Gegner")
## ID des Gegners (siehe `EnemyDef.id`, z. B. "skeleton_melee"). Pflicht; ob es ihn gibt, prüft
## `DungeonContent`.
@export var enemy_id: String = ""
## Gesamtanzahl dieser Gegner in der Welle. 0 = dieser Eintrag spawnt nicht (zum Abschalten eines
## Gegners in einer Welle, ohne den Eintrag zu löschen).
@export var count: int = 0

@export_group("Takt")
## Abstand zwischen zwei Gegnern dieses Eintrags in Millisekunden (größer als 0). Läuft die Welle
## ab, bevor alle `count` Gegner gespawnt sind, spawnt der Rest nicht mehr nach.
@export var interval_ms: float = 0.0
## Obergrenze gleichzeitig lebender Gegner dieses Typs. 0 = unbegrenzt (`maxAlive` der Referenz
## weggelassen).
@export var max_alive: int = 0


## Ist die Zahl gleichzeitig lebender Gegner dieses Eintrags begrenzt?
func has_alive_limit() -> bool:
	return max_alive > 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if enemy_id.is_empty():
		problems.append("enemy_id fehlt.")
	if count < 0:
		problems.append("count darf nicht negativ sein (ist %d)." % count)
	problems.append_array(ConfigChecks.find_positive_problems("interval_ms", interval_ms))
	if max_alive < 0:
		problems.append("max_alive darf nicht negativ sein (ist %d)." % max_alive)
	return problems
