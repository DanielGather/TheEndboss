class_name SpawnSchedule
extends RefCounted
## Der Wellenplan eines Laufs (`SpawnEntryState`, `buildSpawnStates` und `updateSpawning` in
## DungeonWorld.ts in TheIdle, PRD 6.2): je Eintrag jeder Welle, wie viele schon gespawnt sind und
## wie viel Zeit seit dem letzten vergangen ist. Ein Eintrag ist sofort bereit, sobald seine Welle
## aktiv ist, dann folgt je Intervall einer, bis seine Anzahl erreicht ist; vor dem Start der Welle
## und nach ihrem Ende spawnt er nicht (läuft sie ab, spawnt der Rest nie). Ist die Obergrenze aller
## Gegner oder `max_alive` des Eintrags erreicht, wartet er und holt die gesammelte Zeit später
## nach. Wo gespawnt wird, entscheidet `EdgeSpawn`; die Gegner legt `EnemyHorde` an. Zustand eines
## Laufs, nie im Spielstand.

var _entries: Array[WaveSpawnEntryDef] = []
var _waves: Array[DungeonWaveDef] = []
var _spawned_counts: PackedInt32Array = PackedInt32Array()
var _ms_since_last_spawn: PackedFloat64Array = PackedFloat64Array()


## Ein Plan über alle Einträge aller Wellen, in der Reihenfolge der Config.
static func create(waves: Array[DungeonWaveDef]) -> SpawnSchedule:
	var schedule := SpawnSchedule.new()
	for wave in waves:
		for entry in wave.spawns:
			schedule._entries.append(entry)
			schedule._waves.append(wave)
			schedule._spawned_counts.append(0)
			schedule._ms_since_last_spawn.append(entry.interval_ms)
	return schedule


## Ein Schritt bei Laufzeit `elapsed_seconds` (schon um diesen Schritt weitergezählt) mit dem
## gedeckelten Delta. `alive_by_enemy_id` sind die lebenden Gegner je ID (die Summe ist die Zahl
## aller), `max_total_alive` die Obergrenze aller. Gibt die IDs der zu spawnenden Gegner zurück, in
## dieser Reihenfolge; die Zählung des Aufrufers bleibt unverändert.
func advance(
	elapsed_seconds: float,
	delta_ms: float,
	alive_by_enemy_id: Dictionary[String, int],
	max_total_alive: int
) -> Array[String]:
	var alive: Dictionary[String, int] = alive_by_enemy_id.duplicate()
	var total_alive := 0
	for enemy_id in alive:
		total_alive += alive[enemy_id]

	var to_spawn: Array[String] = []
	for index in _entries.size():
		var entry := _entries[index]
		var wave := _waves[index]
		# Ein fertiger Eintrag spawnt nicht mehr (die Schleife unten prüft die Anzahl); eine Welle
		# ohne Ende (`INF`) wird nie überschritten.
		if elapsed_seconds < wave.start_at_sec or elapsed_seconds > wave.end_at_sec:
			continue

		_ms_since_last_spawn[index] += delta_ms
		while (
			_spawned_counts[index] < entry.count
			and _ms_since_last_spawn[index] >= entry.interval_ms
		):
			if total_alive >= max_total_alive:
				break
			if entry.has_alive_limit() and alive.get(entry.enemy_id, 0) >= entry.max_alive:
				break
			to_spawn.append(entry.enemy_id)
			alive[entry.enemy_id] = alive.get(entry.enemy_id, 0) + 1
			total_alive += 1
			_spawned_counts[index] += 1
			_ms_since_last_spawn[index] -= entry.interval_ms
	return to_spawn


## Sind alle Einträge vollständig gespawnt?
func has_spawned_everything() -> bool:
	for index in _entries.size():
		if _spawned_counts[index] < _entries[index].count:
			return false
	return true
