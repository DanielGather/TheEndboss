class_name DungeonBossDef
extends Resource
## Der Anschluss für einen Boss in einem Dungeon (`boss` der `DungeonDef` in
## PRD_Dungeon_Skalierung 10, Schritt 13): Wann er erscheint, ob der Director währenddessen ruht und
## ob er mit der Stufe wächst. Der Boss selbst (Verhalten, Werte, Sprites) folgt in einem eigenen
## PRD; hier gibt es nur die Schnittstelle. Der Lauf meldet den Zeitpunkt (`DungeonRun.is_boss_due`,
## Signal `DungeonWorld.boss_spawn_requested`) und erwartet die Meldung, dass der Boss besiegt ist
## (`DungeonRun.report_boss_killed`), die die Endbedingung `BossKilledEndCondition` erfüllt.

@export_group("Boss")
## ID des Bosses (z. B. "warlock"); das Boss-Framework nimmt sie entgegen. Pflicht.
@export var boss_id: String = ""
## Ab welcher Laufzeit in Sekunden er erscheint (mindestens 0). Beispiel: 240.
@export var spawn_at_sec: float = 240.0

@export_group("Ablauf")
## Ruht der Director, solange der Boss lebt? Dann kommen keine neuen Gegner aus dem Pool dazu.
@export var stop_director_during_boss: bool = true

@export_group("Skalierung")
## Wächst der Boss mit der Stufe? Aus = Daniel balanciert den Boss komplett selbst.
@export var scale_with_tier: bool = false
## Andere Skalierung von Leben und Schaden des Bosses (nur mit `scale_with_tier`, optional).
@export var scaling: EnemyScalingOverride


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob es den Boss gibt, prüft das Boss-Framework.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if boss_id.is_empty():
		problems.append("boss_id fehlt.")
	problems.append_array(ConfigChecks.find_non_negative_problems("spawn_at_sec", spawn_at_sec))
	if scaling != null:
		if not scale_with_tier:
			problems.append("scaling braucht scale_with_tier.")
		for scaling_problem in scaling.find_problems():
			problems.append("scaling: %s" % scaling_problem)
	return problems
