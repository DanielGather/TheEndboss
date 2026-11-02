class_name DungeonEnemyOverride
extends Resource
## Überschreibungen eines Gegners, die nur in einem Dungeon (oder auf einer Stufe eines Dungeons)
## gelten (`enemyOverrides[enemyId]` in PRD_Dungeon_Skalierung 10): andere Basiswerte und/oder eine
## andere Skalierung. Beispiel: In der Krypta hat das Skelett 25 statt 10 Leben.

@export_group("Gegner")
## ID des Gegners (siehe `EnemyDef.id`, z. B. "skeleton_melee"). Pflicht; ob es ihn gibt, prüft
## `DungeonContent`.
@export var enemy_id: String = ""

@export_group("Überschreibungen")
## Andere Basiswerte (optional, leer = die des Gegnertyps).
@export var base: EnemyBaseOverride
## Andere Skalierung (optional, leer = die der Ebene darunter).
@export var scaling: EnemyScalingOverride


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob der Gegner existiert und die Basisfelder zu
## ihm passen, prüft `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if enemy_id.is_empty():
		problems.append("enemy_id fehlt.")
	if base == null and scaling == null:
		problems.append("base und scaling fehlen: Die Überschreibung ändert nichts.")
	if base != null:
		for base_problem in base.find_problems():
			problems.append("base: %s" % base_problem)
	if scaling != null:
		for scaling_problem in scaling.find_problems():
			problems.append("scaling: %s" % scaling_problem)
	return problems
