class_name DungeonWaveDef
extends Resource
## Eine Welle des Dungeons (`DungeonWave` in waveTypes.ts in TheIdle): ab wann sie aktiv ist, bis
## wann und was in ihr spawnt. Wellen dürfen sich zeitlich überlappen (PRD 6.2, "additiv"). Alle
## Wellen stehen in der `DungeonConfig`.

@export_group("Zeit")
## Ab welcher Laufzeit in Sekunden die Welle aktiv wird (mindestens 0).
@export var start_at_sec: float = 0.0
## Bis zu welcher Laufzeit in Sekunden gespawnt wird; danach spawnt dieser Eintrag nie wieder.
## INF = bis zum Dungeon-Ende (`endAtSec` der Referenz weggelassen).
@export var end_at_sec: float = INF

@export_group("Anzeige")
## Hinweis im HUD, wenn die Welle beginnt (optional, leer = keiner). Beispiel: "Horde!".
@export var label: String = ""

@export_group("Gegner")
## Was in der Welle spawnt (mindestens ein Eintrag).
@export var spawns: Array[WaveSpawnEntryDef] = []


## Hat die Welle ein eigenes Ende?
func has_end() -> bool:
	return is_finite(end_at_sec)


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Gegner existieren, prüft
## `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(start_at_sec) or start_at_sec < 0.0:
		problems.append("start_at_sec muss endlich und mindestens 0 sein (ist %s)." % start_at_sec)
	if is_nan(end_at_sec) or end_at_sec <= start_at_sec:
		problems.append(
			"end_at_sec (%s) muss nach start_at_sec (%s) liegen." % [end_at_sec, start_at_sec]
		)

	if spawns.is_empty():
		problems.append("spawns ist leer.")
	for spawn_index in spawns.size():
		var entry := spawns[spawn_index]
		if entry == null:
			problems.append("spawns[%d] fehlt." % spawn_index)
			continue
		for entry_problem in entry.validate():
			problems.append("spawns[%d]: %s" % [spawn_index, entry_problem])
	return problems
