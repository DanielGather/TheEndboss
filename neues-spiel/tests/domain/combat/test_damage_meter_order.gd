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


# Etappe 5: Ein Vergleich nur mit dem Nachbarn ließe eine Kette knapp beieinander liegender Zeilen
# von der echten Reihenfolge abdriften; mit `max_rows` verschwände so eine starke Zeile. Eine Zeile
# steht deshalb nie unter einer, die sie um mehr als die Hysterese übertrifft.
func test_a_row_overtakes_every_row_it_beats_not_only_its_neighbour() -> void:
	var rows: Array[DamageMeterRow] = [
		_row(&"meteor_shower", 128.0),
		_row(&"firewave", 118.0),
		_row(&"pulse", 109.0),
		_row(&"fireball", 100.0),
	]
	var previous: Array[StringName] = [&"fireball", &"pulse", &"firewave", &"meteor_shower"]

	var ordered := DamageMeterOrder.stabilize(previous, rows, 10.0)

	for lower in ordered.size():
		for upper in lower:
			assert_true(
				ordered[lower].dps_since_gain <= ordered[upper].dps_since_gain * 1.1,
				"%s steht unter %s" % [ordered[lower].owner_id, ordered[upper].owner_id]
			)
	var ids := _ids(ordered)
	assert_lt(ids.find(&"meteor_shower"), ids.find(&"fireball"), "128 überholt 100, nicht nur 118")


func test_without_previous_order_the_rows_stay_sorted() -> void:
	var rows: Array[DamageMeterRow] = [_row(&"fireball", 100.0), _row(&"pulse", 50.0)]

	var ordered := DamageMeterOrder.stabilize([] as Array[StringName], rows, 10.0)

	assert_eq(_ids(ordered), [&"fireball", &"pulse"] as Array[StringName])
