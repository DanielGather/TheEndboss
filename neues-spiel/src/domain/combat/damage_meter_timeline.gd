class_name DamageMeterTimeline
extends RefCounted
## Der DPS-Verlauf des Damage-Meters (PRD Damage-Meter A3, E5): effektiver Schaden je Zeile in
## Zeitfenstern gleicher Breite ab Laufbeginn. Ein Lauf ohne Ende darf nicht unbegrenzt wachsen:
## Bräuchte ein Treffer mehr als `max_buckets` Fenster, werden je zwei benachbarte zusammengelegt
## und die Breite verdoppelt (so oft wie nötig); alle Zeilen bleiben gleich lang und deckungsgleich.
## Zustand eines Laufs, gefüllt vom `DamageMeterTally`.

## Die Breite eines Fensters (ms); wächst beim Zusammenlegen.
var bucket_ms: float
## Höchstens so viele Fenster.
var max_buckets: int
var _bucket_count: int = 0
var _series: Dictionary[StringName, PackedFloat64Array] = {}


## Fenster von `width_ms` (größer als 0), höchstens `bucket_limit` (mindestens 2).
static func create(width_ms: float, bucket_limit: int) -> DamageMeterTimeline:
	var timeline := DamageMeterTimeline.new()
	timeline.bucket_ms = maxf(width_ms, 1.0)
	timeline.max_buckets = maxi(bucket_limit, 2)
	return timeline


## Bucht `amount` Schaden der Zeile `owner_id` zur Laufzeit `run_ms`.
func add(owner_id: StringName, run_ms: float, amount: float) -> void:
	var index := _index_of(run_ms)
	while index >= max_buckets:
		_merge_pairs()
		index = _index_of(run_ms)
	_bucket_count = maxi(_bucket_count, index + 1)
	var series: PackedFloat64Array = _series.get(owner_id, PackedFloat64Array())
	if series.size() < _bucket_count:
		series.resize(_bucket_count)
	series[index] += amount
	_series[owner_id] = series


## Wie viele Fenster es gibt (bis zum letzten mit Schaden).
func get_bucket_count() -> int:
	return _bucket_count


## Die Zeilen mit Schaden im Verlauf, in der Reihenfolge ihres ersten Schadens.
func get_owner_ids() -> Array[StringName]:
	var owner_ids: Array[StringName] = []
	owner_ids.assign(_series.keys())
	return owner_ids


## Der Schaden der Zeile je Fenster (`get_bucket_count` Einträge; ohne Schaden lauter 0).
func get_series(owner_id: StringName) -> PackedFloat64Array:
	var series: PackedFloat64Array = _series.get(owner_id, PackedFloat64Array()).duplicate()
	series.resize(_bucket_count)
	return series


## Schaden je Sekunde der Zeile im Fenster `index`.
func get_dps(owner_id: StringName, index: int) -> float:
	var series: PackedFloat64Array = _series.get(owner_id, PackedFloat64Array())
	if index < 0 or index >= series.size():
		return 0.0
	return series[index] / (bucket_ms / 1000.0)


func _index_of(run_ms: float) -> int:
	return maxi(0, floori(run_ms / bucket_ms))


## Legt je zwei Fenster zusammen: aus 0+1 wird 0, aus 2+3 wird 1, …; die Breite verdoppelt sich.
func _merge_pairs() -> void:
	for owner_id: StringName in _series:
		var old := _series[owner_id]
		var merged := PackedFloat64Array()
		merged.resize(ceili(old.size() / 2.0))
		for index in old.size():
			merged[floori(index / 2.0)] += old[index]
		_series[owner_id] = merged
	_bucket_count = ceili(_bucket_count / 2.0)
	bucket_ms *= 2.0
