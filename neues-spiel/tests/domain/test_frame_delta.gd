extends GutTest

# Neu, ohne TS-Vorlage (Beschluss 24): In der Referenz deckelt die Tick-Engine das Delta
# (`maxTickDeltaMs`). Es gibt keinen Tick mehr; die Echtzeit-Läufe (Boss, später Dungeon) deckeln
# das Delta jedes Frames selbst auf `max_frame_delta_ms` aus der `GameConfig`. Größere Lücken
# (Ruckler, gezogenes Fenster) werden verworfen, nicht nachgeholt.


func test_a_normal_frame_is_not_changed() -> void:
	assert_almost_eq(FrameDelta.cap_ms(16.7, 1000), 16.7, 0.0001)


func test_a_frame_longer_than_the_cap_is_cut_to_the_cap() -> void:
	assert_eq(FrameDelta.cap_ms(5000.0, 1000), 1000.0)


func test_a_frame_exactly_at_the_cap_is_kept() -> void:
	assert_eq(FrameDelta.cap_ms(1000.0, 1000), 1000.0)


func test_the_cap_comes_from_the_parameter() -> void:
	assert_eq(FrameDelta.cap_ms(250.0, 100), 100.0)
	assert_eq(FrameDelta.cap_ms(250.0, 500), 250.0)


func test_a_negative_delta_counts_as_no_time() -> void:
	# Eine Uhr, die springt, darf die Figur nicht rückwärts laufen lassen.
	assert_eq(FrameDelta.cap_ms(-30.0, 1000), 0.0)


func test_no_time_stays_no_time() -> void:
	assert_eq(FrameDelta.cap_ms(0.0, 1000), 0.0)
