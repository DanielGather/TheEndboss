extends GutTest

# Portiert aus `formatElapsed` (DungeonHud.tsx) und `formatDuration` (DungeonResultScreen.tsx) in
# TheIdle, ohne TS-Test: m:ss, abgerundet, Minuten über 59 hinaus. Neu: eine negative Zeit (gibt es
# im Lauf nicht) zeigt 0:00 statt "-1:59".


func test_seconds_below_a_minute_have_a_leading_zero() -> void:
	assert_eq(ElapsedTimeFormat.format_elapsed(0.0), "0:00")
	assert_eq(ElapsedTimeFormat.format_elapsed(5.0), "0:05")
	assert_eq(ElapsedTimeFormat.format_elapsed(59.0), "0:59")


func test_a_started_second_does_not_count() -> void:
	assert_eq(ElapsedTimeFormat.format_elapsed(5.999), "0:05")
	assert_eq(ElapsedTimeFormat.format_elapsed(59.99), "0:59")


func test_minutes_and_seconds() -> void:
	assert_eq(ElapsedTimeFormat.format_elapsed(60.0), "1:00")
	assert_eq(ElapsedTimeFormat.format_elapsed(65.4), "1:05")
	assert_eq(ElapsedTimeFormat.format_elapsed(300.0), "5:00")


func test_minutes_grow_beyond_an_hour() -> void:
	assert_eq(ElapsedTimeFormat.format_elapsed(3661.0), "61:01")


func test_a_negative_time_shows_zero() -> void:
	assert_eq(ElapsedTimeFormat.format_elapsed(-1.0), "0:00")
