class_name SpawnPlanner
extends RefCounted
## Die Auswahllogik des Directors (`planSpawns` in PRD_Dungeon_Skalierung 7.3, Schritte a bis e und
## g): Aus den Einträgen des Pools, die jetzt verfügbar sind, wird nach Gewicht ein Eintrag gewählt,
## eine Packgröße gewürfelt und gekauft, bis das Konto für den Gewählten nicht reicht oder
## `max_spawns_per_tick` erreicht ist. Rein (Regel 5): Zufall kommt als Parameter, gleicher Seed und
## gleicher Zustand geben denselben Plan. Die Würfe geschehen immer in der Reihenfolge Eintrag,
## Packgröße, Seite, Ort.

var _entries: Array[EnemyPoolEntry] = []
var _entry_costs: PackedFloat64Array = PackedFloat64Array()
var _director: DirectorConfig
var _elite: EliteConfig
var _elite_chance_multiplier: float = 1.0
var _tier: int = 1


## Ein Planer über den Pool einer Stufe. `entry_costs` sind die Credits je Exemplar, parallel zu
## `entries` (`EnemyPoolEntry.get_cost`).
static func create(
	entries: Array[EnemyPoolEntry],
	entry_costs: PackedFloat64Array,
	director: DirectorConfig,
	elite: EliteConfig,
	tier: int,
	elite_chance_multiplier: float = 1.0
) -> SpawnPlanner:
	assert(entries.size() == entry_costs.size(), "Zu jedem Eintrag gehört ein Preis.")
	var planner := SpawnPlanner.new()
	planner._entries = entries
	planner._entry_costs = entry_costs
	planner._director = director
	planner._elite = elite
	planner._elite_chance_multiplier = elite_chance_multiplier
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
		var candidates := _find_candidates(elapsed_seconds, alive)
		if candidates.is_empty():
			break
		var entry_index := _pick_by_weight(candidates, minutes, rng)
		# Ist der Gewählte noch zu teuer, spart der Director (die Credits bleiben im Konto), statt
		# etwas Billigeres zu nehmen: Sonst käme ein teurer Gegner nie vor, weil das Konto immer
		# gleich für Billiges ausgegeben würde. Die Wahl wird im nächsten Takt neu gewürfelt.
		if _entry_costs[entry_index] * _entries[entry_index].pack_min > remaining_credits:
			break
		var group := _buy_pack(
			entry_index, remaining_credits, alive, max_total_alive - alive_total, minutes, rng
		)
		spawn_plan.add(group)
		remaining_credits -= group.cost
		alive[group.enemy_id] = alive.get(group.enemy_id, 0) + group.count
		alive_total += group.count
	return spawn_plan


## Die Indizes der Einträge, aus denen jetzt gewählt wird: verfügbar und unter `max_alive`. Ob der
## gewählte bezahlbar ist, entscheidet der Einkauf (er spart dann, siehe `plan`).
func _find_candidates(elapsed_seconds: float, alive: Dictionary[String, int]) -> Array[int]:
	var candidates: Array[int] = []
	for entry_index in _entries.size():
		var entry := _entries[entry_index]
		if not entry.is_available(elapsed_seconds, _tier):
			continue
		if entry.max_alive > 0 and alive.get(entry.enemy_id, 0) >= entry.max_alive:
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
	minutes: float,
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
	var elite_count := _roll_elite_count(pack_size, minutes, rng)
	var cost := unit_cost * pack_size + unit_cost * (_elite.cost_multiplier - 1.0) * elite_count
	return SpawnGroup.create(entry.enemy_id, pack_size, cost, side, along_roll, elite_count)


## Wie viele des Packs Elites sind (PRD 7.3 e): Jedes Exemplar wird gewürfelt; ein Elite kostet
## `cost_multiplier` mal so viel. Weicht vom PRD ab: Das PRD lässt ein Exemplar normal, wenn das
## Konto den Aufschlag nicht deckt. Der Director gibt sein Konto aber laufend bis auf einen Rest
## aus, dann gäbe es nie einen Elite. Deshalb kauft er den Elite auf Kredit: Das Konto darf dadurch
## ins Minus gehen und füllt sich aus den nächsten Einnahmen, solange kauft er nichts (der Elite
## kostet also wirklich das Mehrfache).
func _roll_elite_count(pack_size: int, minutes: float, rng: RandomNumberGenerator) -> int:
	var chance := EliteRoll.get_chance(_elite, _tier, minutes, _elite_chance_multiplier)
	var elite_count := 0
	for _unit in pack_size:
		if EliteRoll.roll_is_elite(chance, rng):
			elite_count += 1
	return elite_count


func _get_allowed_sides() -> Array[DirectorConfig.Side]:
	var sides: Array[DirectorConfig.Side] = []
	for side: DirectorConfig.Side in DirectorConfig.Side.values():
		if _director.spawn_sides & side != 0:
			sides.append(side)
	return sides
