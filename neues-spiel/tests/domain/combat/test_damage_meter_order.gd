extends GutTest

# Die ruhige Reihenfolge des Live-Meters (PRD Damage-Meter A5, Etappe 2): Eine Zeile überholt erst,
# wenn sie um mehr als die Hysterese vorn liegt; neue Zeilen kommen hinten dazu und steigen nach
# derselben Regel auf, verschwundene fallen weg.


func _row(owner_id: StringName, dps: float) -> DamageMeterRow:
	var row := DamageMeterRow.new()
	row.owner_id = owner_id
	row.dps_since_gain = dps
	return row


func _ids(rows: Array[DamageMeterRow]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for row in rows:
		ids.append(row.owner_id)
	return ids


func test_a_row_within_the_hysteresis_keeps_its_place() -> void:
	var rows: Array[DamageMeterRow] = [_row(&"firewave", 105.0), _row(&"fireball", 100.0)]
	var previous: Array[StringName] = [&"fireball", &"firewave"]

	var ordered := DamageMeterOrder.stabilize(previous, rows, 10.0)

	assert_eq(_ids(ordered), [&"fireball", &"firewave"] as Array[StringName])


func test_a_row_beyond_the_hysteresis_overtakes() -> void:
	var rows: Array[DamageMeterRow] = [_row(&"firewave", 111.0), _row(&"fireball", 100.0)]
	var previous: Array[StringName] = [&"fireball", &"firewave"]

	var ordered := DamageMeterOrder.stabilize(previous, rows, 10.0)

	assert_eq(_ids(ordered), [&"firewave", &"fireball"] as Array[StringName])


func test_a_new_row_climbs_by_the_same_rule_and_gone_rows_drop_out() -> void:
	var rows: Array[DamageMeterRow] = [
		_row(&"meteor_shower", 300.0), _row(&"fireball", 100.0), _row(&"pulse", 95.0)
	]
	var previous: Array[StringName] = [&"firewave", &"pulse", &"fireball"]

	var ordered := DamageMeterOrder.stabilize(previous, rows, 10.0)

	assert_eq(_ids(ordered), [&"meteor_shower", &"pulse", &"fireball"] as Array[StringName])


func test_without_previous_order_the_rows_stay_sorted() -> void:
	var rows: Array[DamageMeterRow] = [_row(&"fireball", 100.0), _row(&"pulse", 50.0)]

	var ordered := DamageMeterOrder.stabilize([] as Array[StringName], rows, 10.0)

	assert_eq(_ids(ordered), [&"fireball", &"pulse"] as Array[StringName])
