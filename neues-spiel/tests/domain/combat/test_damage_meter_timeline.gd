extends GutTest

# Der DPS-Verlauf des Damage-Meters (PRD Damage-Meter A3, Etappe 2): Schaden je Zeile in
# Zeitfenstern; ab der Höchstzahl werden je zwei Fenster zusammengelegt, alle Zeilen bleiben gleich
# lang.


func test_damage_lands_in_the_window_of_its_time() -> void:
	var timeline := DamageMeterTimeline.create(1000.0, 10)

	timeline.add(&"fireball", 500.0, 10.0)
	timeline.add(&"fireball", 900.0, 5.0)
	timeline.add(&"fireball", 2500.0, 7.0)

	assert_eq(timeline.get_bucket_count(), 3)
	assert_eq(timeline.get_series(&"fireball"), PackedFloat64Array([15.0, 0.0, 7.0]))
	assert_almost_eq(timeline.get_dps(&"fireball", 0), 15.0, 0.0001)


func test_all_rows_have_the_same_length() -> void:
	var timeline := DamageMeterTimeline.create(1000.0, 10)

	timeline.add(&"fireball", 100.0, 1.0)
	timeline.add(&"firewave", 4200.0, 2.0)

	assert_eq(timeline.get_series(&"fireball"), PackedFloat64Array([1.0, 0.0, 0.0, 0.0, 0.0]))
	assert_eq(timeline.get_series(&"firewave"), PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 2.0]))
	assert_eq(timeline.get_series(&"pulse"), PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0]))
	assert_eq(timeline.get_owner_ids(), [&"fireball", &"firewave"] as Array[StringName])


func test_past_the_limit_two_windows_become_one() -> void:
	var timeline := DamageMeterTimeline.create(1000.0, 4)
	for second in 4:
		timeline.add(&"fireball", second * 1000.0, 1.0 + second)

	timeline.add(&"fireball", 4000.0, 10.0)

	assert_eq(timeline.bucket_ms, 2000.0)
	assert_eq(timeline.get_bucket_count(), 3)
	assert_eq(timeline.get_series(&"fireball"), PackedFloat64Array([3.0, 7.0, 10.0]))
	assert_almost_eq(timeline.get_dps(&"fireball", 1), 3.5, 0.0001)


func test_a_long_gap_merges_as_often_as_needed() -> void:
	var timeline := DamageMeterTimeline.create(1000.0, 4)
	timeline.add(&"fireball", 0.0, 1.0)
	timeline.add(&"firewave", 1500.0, 2.0)

	timeline.add(&"fireball", 9000.0, 4.0)

	assert_eq(timeline.bucket_ms, 4000.0)
	assert_eq(timeline.get_series(&"fireball"), PackedFloat64Array([1.0, 0.0, 4.0]))
	assert_eq(timeline.get_series(&"firewave"), PackedFloat64Array([2.0, 0.0, 0.0]))


func test_the_tally_books_effective_damage_into_the_timeline() -> void:
	var tally := DamageMeterTally.create(10000.0, 5000.0, 240)
	var source := DamageMeterSource.create(
		DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_DIRECT
	)

	tally.record_hit(source, 30.0, 70.0, false, false, true, 6000.0)

	var timeline := tally.get_timeline()
	assert_eq(timeline.get_series(&"fireball"), PackedFloat64Array([0.0, 30.0]), "ohne Overkill")
