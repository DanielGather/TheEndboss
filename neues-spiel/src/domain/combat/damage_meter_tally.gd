class_name DamageMeterTally
extends RefCounted
## Das Zählwerk des Damage-Meters (PRD Damage-Meter A3): Es sammelt je Zeile und Teil
## (`DamageMeterSource`) den effektiven Schaden, Overkill, Treffer, Takte, Krits, höchste Treffer
## und Kills, dazu die aktive Zeit jeder Zeile, den DPS-Verlauf, Heilung, Absorb und die gewählten
## Karten. Rein beobachtend: Es ändert nichts am Kampf. Ohne Node und ohne Uhr; die Laufzeit
## (`run_ms`, gedeckelte Deltas ohne Pause) kommt als Parameter. Zustand eines Laufs (E8: nicht
## gespeichert).
##
## Aktive Zeit (E2): `activate` beim Erhalt (Start-Zauber ab 0, Karten ab ihrer Wahl),
## `deactivate` beim Verschmelzen; was die Zeile bis dahin gemacht hat, bleibt stehen. Eine Zeile,
## die nie aktiviert wurde (Relikte, Kunstwerke, „Sonstiges“), gilt als ab Laufbeginn verfügbar.
## Solange eine Zeile kürzer als die Anlaufzeit aktiv ist, rechnet ihre DPS mit der Anlaufzeit.

## Absorb der eigenen Barriere (auch der aus Überfluss: beide sind dieselbe Barriere).
const ABSORB_BARRIER: StringName = &"barrier"

## Namen von Zeilen, die in diesem Lauf anders heißen als in der Config (die Formen im Element des
## Start-Zaubers, PRD Karten, Builds und Entwicklungen 11). Zeile → Name.
var owner_names: Dictionary[StringName, String] = {}
var _dps_min_active_ms: float
var _owners: Dictionary[StringName, OwnerTally] = {}
var _timeline: DamageMeterTimeline
var _heals: Dictionary[StringName, float] = {}
var _absorbs: Dictionary[StringName, float] = {}
var _card_picks: Array[DamageMeterCardPick] = []
var _total_effective: float = 0.0
var _total_overkill: float = 0.0
var _kill_count: int = 0


## Was eine Zeile gesammelt hat: ihre Summen, die ihrer Teile und ihre aktive Zeit.
class OwnerTally:
	var totals: DamageMeterRow = DamageMeterRow.new()
	var parts: Dictionary[StringName, DamageMeterRow] = {}
	var was_activated: bool = false
	## Seit wann sie aktiv ist (ms); negativ = gerade nicht.
	var active_since_ms: float = -1.0
	## Die aktive Zeit früherer Abschnitte (ms).
	var active_before_ms: float = 0.0

	func get_active_ms(run_ms: float) -> float:
		if not was_activated:
			return maxf(run_ms, 0.0)
		var running := maxf(run_ms - active_since_ms, 0.0) if active_since_ms >= 0.0 else 0.0
		return active_before_ms + running


## Der Name dieser Zeile: der des Laufs (`owner_names`), sonst der der Config, sonst ihre ID.
func get_owner_name(owner_id: StringName, config: DamageMeterConfig) -> String:
	if owner_names.has(owner_id):
		return owner_names[owner_id]
	return config.owner_names.get(owner_id, String(owner_id))


## Mit den Werten der `DamageMeterConfig`: Anlaufzeit (ms), Breite der Zeitfenster (ms) und höchste
## Zahl der Fenster.
static func create(
	dps_min_active_ms: float, timeline_bucket_ms: float, timeline_max_buckets: int
) -> DamageMeterTally:
	var tally := DamageMeterTally.new()
	tally._dps_min_active_ms = maxf(dps_min_active_ms, 0.0)
	tally._timeline = DamageMeterTimeline.create(timeline_bucket_ms, timeline_max_buckets)
	return tally


## Mit den Werten aus `config` (`null` ohne Config: dann zählt nichts, z. B. in der Simulation).
static func from_config(config: DamageMeterConfig) -> DamageMeterTally:
	if config == null:
		return null
	return create(config.dps_min_active_ms, config.timeline_bucket_ms, config.timeline_max_buckets)


## Ein Treffer oder Takt (`is_tick`) der Quelle `source` (`null` = „Sonstiges“) zur Laufzeit
## `run_ms`: `effective` ist das abgezogene Leben plus der geschluckte Gegner-Schild, `overkill`
## der Rest. Ein Treffer ohne beides und ohne Kill zählt nicht (A2: Zug, Kälte ohne Schaden).
func record_hit(
	source: DamageMeterSource,
	effective: float,
	overkill: float,
	is_crit: bool,
	is_tick: bool,
	was_kill: bool,
	run_ms: float
) -> void:
	effective = maxf(effective, 0.0)
	overkill = maxf(overkill, 0.0)
	if effective <= 0.0 and overkill <= 0.0 and not was_kill:
		return
	var owner_id := source.owner_id if source != null else DamageMeterSource.OWNER_OTHER
	var part_id := source.part_id if source != null else DamageMeterSource.PART_DIRECT
	var owner := _get_or_add(owner_id)
	if not owner.parts.has(part_id):
		owner.parts[part_id] = DamageMeterRow.new()
	for row: DamageMeterRow in [owner.totals, owner.parts[part_id]]:
		_count(row, effective, overkill, is_crit, is_tick, was_kill)
	_total_effective += effective
	_total_overkill += overkill
	_kill_count += 1 if was_kill else 0
	if effective > 0.0:
		_timeline.add(owner_id, run_ms, effective)


## Die Zeile ist ab `run_ms` verfügbar (Erhalt). Ist sie es schon, ändert sich nichts.
func activate(owner_id: StringName, run_ms: float) -> void:
	var owner := _get_or_add(owner_id)
	if owner.active_since_ms >= 0.0:
		return
	owner.was_activated = true
	owner.active_since_ms = run_ms


## Die Zeile ist ab `run_ms` nicht mehr verfügbar (Verschmelzung); ihre aktive Zeit bleibt stehen.
func deactivate(owner_id: StringName, run_ms: float) -> void:
	var owner := _get_or_add(owner_id)
	if owner.active_since_ms < 0.0:
		return
	owner.active_before_ms += maxf(run_ms - owner.active_since_ms, 0.0)
	owner.active_since_ms = -1.0


## Wie lange die Zeile bis `run_ms` verfügbar war (ms).
func get_active_ms(owner_id: StringName, run_ms: float) -> float:
	var owner: OwnerTally = _owners.get(owner_id, null)
	return owner.get_active_ms(run_ms) if owner != null else maxf(run_ms, 0.0)


## Tatsächlich geheiltes Leben aus der Heilquelle `source_id` (`PlayerVitals.SOURCE_*`).
func record_heal(source_id: StringName, amount: float) -> void:
	if amount > 0.0:
		_heals[source_id] = _heals.get(source_id, 0.0) + amount


## Von der eigenen Barriere geschluckter Schaden (`ABSORB_*`).
func record_absorb(source_id: StringName, amount: float) -> void:
	if amount > 0.0:
		_absorbs[source_id] = _absorbs.get(source_id, 0.0) + amount


## Eine gewählte Karte (`RunLeveling.choose_upgrade`) mit ihrer Stufe nach der Wahl, zur Laufzeit
## `run_ms`; Verschmelzungen und Wandlungen erkennt die Liste an der Seltenheit.
func record_card_pick(option: AbilityUpgradeOption, level: int, run_ms: float) -> void:
	_card_picks.append(DamageMeterCardPick.create(option, level, run_ms))


## Alle Zeilen mit Schaden, Overkill oder Kills, absteigend nach DPS seit Erhalt (bei Gleichstand
## nach Schaden, dann nach ID).
func get_rows(run_ms: float) -> Array[DamageMeterRow]:
	var rows: Array[DamageMeterRow] = []
	for owner_id: StringName in _owners:
		var owner := _owners[owner_id]
		if owner.parts.is_empty():
			continue
		rows.append(_snapshot(owner.totals, owner_id, &"", owner.get_active_ms(run_ms), run_ms))
	rows.sort_custom(_is_ranked_before)
	return rows


## Die Teile einer Zeile, sortiert wie `get_rows`; ihre DPS rechnet mit der aktiven Zeit der Zeile.
func get_parts(owner_id: StringName, run_ms: float) -> Array[DamageMeterRow]:
	var parts: Array[DamageMeterRow] = []
	var owner: OwnerTally = _owners.get(owner_id, null)
	if owner == null:
		return parts
	var active_ms := owner.get_active_ms(run_ms)
	for part_id: StringName in owner.parts:
		parts.append(_snapshot(owner.parts[part_id], owner_id, part_id, active_ms, run_ms))
	parts.sort_custom(_is_ranked_before)
	return parts


## Der DPS-Verlauf (wächst mit dem Lauf; nur lesen).
func get_timeline() -> DamageMeterTimeline:
	return _timeline


## Heilung je Quelle, absteigend.
func get_heals() -> Array[DamageMeterAmount]:
	return _to_amounts(_heals)


## Absorb je Quelle, absteigend.
func get_absorbs() -> Array[DamageMeterAmount]:
	return _to_amounts(_absorbs)


## Die gewählten Karten in der Reihenfolge der Wahl (eine Kopie).
func get_card_picks() -> Array[DamageMeterCardPick]:
	return _card_picks.duplicate()


## Effektiver Schaden aller Zeilen.
func get_total_effective() -> float:
	return _total_effective


## Overkill aller Zeilen.
func get_total_overkill() -> float:
	return _total_overkill


## Kills aller Zeilen.
func get_kill_count() -> int:
	return _kill_count


## Effektiver Schaden aller Zeilen je Sekunde Laufzeit (mindestens die Anlaufzeit).
func get_total_dps(run_ms: float) -> float:
	return _per_second(_total_effective, run_ms)


func _get_or_add(owner_id: StringName) -> OwnerTally:
	if not _owners.has(owner_id):
		_owners[owner_id] = OwnerTally.new()
	return _owners[owner_id]


static func _count(
	row: DamageMeterRow,
	effective: float,
	overkill: float,
	is_crit: bool,
	is_tick: bool,
	was_kill: bool
) -> void:
	row.total_effective += effective
	row.overkill += overkill
	row.highest_hit = maxf(row.highest_hit, effective)
	row.kill_count += 1 if was_kill else 0
	if is_tick:
		row.tick_count += 1
		return
	row.hit_count += 1
	if is_crit:
		row.crit_count += 1
		row.highest_crit = maxf(row.highest_crit, effective)


func _snapshot(
	counted: DamageMeterRow,
	owner_id: StringName,
	part_id: StringName,
	active_ms: float,
	run_ms: float
) -> DamageMeterRow:
	var row := DamageMeterRow.new()
	row.owner_id = owner_id
	row.part_id = part_id
	row.total_effective = counted.total_effective
	row.overkill = counted.overkill
	row.hit_count = counted.hit_count
	row.tick_count = counted.tick_count
	row.crit_count = counted.crit_count
	row.highest_hit = counted.highest_hit
	row.highest_crit = counted.highest_crit
	row.kill_count = counted.kill_count
	row.active_ms = active_ms
	row.dps_since_gain = _per_second(counted.total_effective, active_ms)
	row.dps_over_run = _per_second(counted.total_effective, run_ms)
	return row


## Schaden je Sekunde über `duration_ms`, mindestens die Anlaufzeit; 0 ohne Dauer.
func _per_second(damage: float, duration_ms: float) -> float:
	var counted_ms := maxf(duration_ms, _dps_min_active_ms)
	return damage / (counted_ms / 1000.0) if counted_ms > 0.0 else 0.0


static func _is_ranked_before(first: DamageMeterRow, second: DamageMeterRow) -> bool:
	if first.dps_since_gain != second.dps_since_gain:
		return first.dps_since_gain > second.dps_since_gain
	if first.total_effective != second.total_effective:
		return first.total_effective > second.total_effective
	return (
		String(first.owner_id) + String(first.part_id)
		< String(second.owner_id) + String(second.part_id)
	)


static func _to_amounts(sums: Dictionary[StringName, float]) -> Array[DamageMeterAmount]:
	var amounts: Array[DamageMeterAmount] = []
	for source_id: StringName in sums:
		amounts.append(DamageMeterAmount.create(source_id, sums[source_id]))
	amounts.sort_custom(
		func(first: DamageMeterAmount, second: DamageMeterAmount) -> bool:
			if first.amount != second.amount:
				return first.amount > second.amount
			return String(first.source_id) < String(second.source_id)
	)
	return amounts
