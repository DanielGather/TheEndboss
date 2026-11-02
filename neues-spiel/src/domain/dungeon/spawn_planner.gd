class_name SpawnPlanner
extends RefCounted
## Die Auswahllogik des Directors (`planSpawns` in PRD_Dungeon_Skalierung 7.3, Schritte a bis d und
## g; der Elite-Wurf e kommt mit PRD-Schritt 9): Aus den Einträgen des Pools, die jetzt verfügbar
## sind, wird nach Gewicht ein Eintrag gewählt, eine Packgröße gewürfelt und gekauft, bis kein
## Eintrag mehr passt oder `max_spawns_per_tick` erreicht ist. Rein (Regel 5): Zufall kommt als
## Parameter, gleicher Seed und gleicher Zustand geben denselben Plan. Die Würfe geschehen immer in
## der Reihenfolge Eintrag, Packgröße, Seite, Ort.

var _entries: Array[EnemyPoolEntry] = []
var _entry_costs: PackedFloat64Array = PackedFloat64Array()
var _director: DirectorConfig
var _tier: int = 1


## Ein Planer über den Pool einer Stufe. `entry_costs` sind die Credits je Exemplar, parallel zu
## `entries` (`EnemyPoolEntry.get_cost`).
static func create(
	entries: Array[EnemyPoolEntry],
	entry_costs: PackedFloat64Array,
	director: DirectorConfig,
	tier: int
) -> SpawnPlanner:
	assert(entries.size() == entry_costs.size(), "Zu jedem Eintrag gehört ein Preis.")
	var planner := SpawnPlanner.new()
	planner._entries = entries
	planner._entry_costs = entry_costs
	planner._director = director
	planner._tier = tier
	return planner


## Der Plan für ein Konto von `credits` bei Laufzeit `elapsed_seconds`. `alive_by_enemy_id` sind
## die lebenden Gegner je ID, `total_alive` alle (auch feste Wellen), `max_total_alive` die
## Obergrenze aller (ist sie erreicht, endet der Einkauf). Die Eingaben bleiben unverändert.
func plan(
	credits: float,
	elapsed_seconds: float,
	alive_by_enemy_id: Dictionary[String, int],
	total_alive: int,
	max_total_alive: int,
	rng: RandomNumberGenerator
) -> SpawnPlan:
	var spawn_plan := SpawnPlan.new()
	var alive := alive_by_enemy_id.duplicate()
	var remaining_credits := credits
	var alive_total := total_alive
	var minutes := elapsed_seconds / RunEnemyScaling.SECONDS_PER_MINUTE

	for _purchase in _director.max_spawns_per_tick:
		if alive_total >= max_total_alive:
			break
		var candidates := _find_candidates(remaining_credits, elapsed_seconds, alive)
		if candidates.is_empty():
			break
		var entry_index := _pick_by_weight(candidates, minutes, rng)
		var group := _buy_pack(
			entry_index, remaining_credits, alive, max_total_alive - alive_total, rng
		)
		spawn_plan.add(group)
		remaining_credits -= group.cost
		alive[group.enemy_id] = alive.get(group.enemy_id, 0) + group.count
		alive_total += group.count
	return spawn_plan


## Die Indizes der Einträge, die jetzt gekauft werden dürfen: verfügbar, unter `max_alive` und für
## mindestens ein kleinstes Pack bezahlbar.
func _find_candidates(
	credits: float, elapsed_seconds: float, alive: Dictionary[String, int]
) -> Array[int]:
	var candidates: Array[int] = []
	for entry_index in _entries.size():
		var entry := _entries[entry_index]
		if not entry.is_available(elapsed_seconds, _tier):
			continue
		if entry.max_alive > 0 and alive.get(entry.enemy_id, 0) >= entry.max_alive:
			continue
		if _entry_costs[entry_index] * entry.pack_min > credits:
			continue
		candidates.append(entry_index)
	return candidates


## Ein Eintrag nach Gewicht (`weight` mal Kurve nach Minuten). Hat keiner ein Gewicht, der erste.
func _pick_by_weight(candidates: Array[int], minutes: float, rng: RandomNumberGenerator) -> int:
	var total_weight := 0.0
	for entry_index in candidates:
		total_weight += _entries[entry_index].get_weight(minutes)
	var roll := rng.randf() * total_weight
	for entry_index in candidates:
		roll -= _entries[entry_index].get_weight(minutes)
		if roll < 0.0:
			return entry_index
	return candidates[candidates.size() - 1]


## Würfelt Packgröße, Seite und Ort. Die Größe wird auf das begrenzt, was das Konto und `max_alive`
## zulassen, und auf den Platz unter der Gesamtgrenze (nie unter 1).
func _buy_pack(
	entry_index: int,
	credits: float,
	alive: Dictionary[String, int],
	room_for_enemies: int,
	rng: RandomNumberGenerator
) -> SpawnGroup:
	var entry := _entries[entry_index]
	var unit_cost := _entry_costs[entry_index]
	var pack_size := rng.randi_range(entry.pack_min, entry.pack_max)
	pack_size = mini(pack_size, floori(credits / unit_cost))
	if entry.max_alive > 0:
		pack_size = mini(pack_size, entry.max_alive - alive.get(entry.enemy_id, 0))
	pack_size = maxi(mini(pack_size, room_for_enemies), 1)

	var sides := _get_allowed_sides()
	var side := sides[rng.randi_range(0, sides.size() - 1)]
	var along_roll := rng.randf()
	return SpawnGroup.create(entry.enemy_id, pack_size, unit_cost * pack_size, side, along_roll)


func _get_allowed_sides() -> Array[DirectorConfig.Side]:
	var sides: Array[DirectorConfig.Side] = []
	for side: DirectorConfig.Side in DirectorConfig.Side.values():
		if _director.spawn_sides & side != 0:
			sides.append(side)
	return sides
