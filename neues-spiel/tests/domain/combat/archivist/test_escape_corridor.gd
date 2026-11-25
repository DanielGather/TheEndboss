extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.8 und 15): der Flucht-Korridor. Kamera 280 je Sekunde, Leere
# 80 breit mit 40 % je Sekunde, Muster 8 + 5 + 6 + 6 s.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VIEW: Vector2 = Vector2(1824.0, 1008.0)

var gameplay: ArchivistGameplayConfig
var corridor: EscapeCorridor
var rng: RandomNumberGenerator
var player: CircleHitbox


func before_each() -> void:
	gameplay = (load(GAMEPLAY) as ArchivistGameplayConfig).duplicate(true)
	corridor = EscapeCorridor.create(gameplay.corridor, gameplay.tile_size, VIEW)
	rng = RandomNumberGenerator.new()
	rng.seed = 4
	player = CircleHitbox.create(corridor.get_start_position(), 18.0)


## Die Figur läuft außerhalb der Geschosse mit.
func _run(seconds: float) -> void:
	for step in roundi(seconds * 20.0):
		player.center = Vector2(corridor.get_view().position.x + 500.0, 0.0)
		corridor.advance(50.0, player, rng)


func test_the_camera_runs_and_the_corridor_lasts_the_whole_phase() -> void:
	assert_eq(corridor.get_area(), Rect2(0.0, 1400.0, 8832.0, 432.0))
	assert_eq(corridor.get_view(), Rect2(0.0, 1112.0, 1824.0, 1008.0))
	_run(10.0)
	assert_almost_eq(corridor.get_view().position.x, 2800.0, 0.01)
	_run(15.0)
	assert_almost_eq(corridor.get_view().position.x, 7000.0, 0.01)
	_run(5.0)
	assert_almost_eq(corridor.get_view().end.x, 8832.0, 0.01, "am Ende steht sie")


func test_the_play_rect_is_the_visible_floor() -> void:
	_run(1.0)
	assert_almost_eq(corridor.get_play_rect().position.x, 280.0, 0.01)
	assert_almost_eq(corridor.get_play_rect().size.x, 1824.0, 0.01)
	assert_eq(corridor.get_play_rect().size.y, 432.0)
	assert_true(corridor.get_play_rect().has_point(corridor.get_boss_position()))


func test_the_void_hurts_four_times_a_second() -> void:
	for step in 20:
		player.center = Vector2(corridor.get_view().position.x + 79.0, 1600.0)
		corridor.advance(50.0, player, rng)
	assert_eq(corridor.consume_void_ticks(), 4)
	_run(1.0)
	assert_eq(corridor.consume_void_ticks(), 0)


func test_the_gap_wanders_at_most_three_tiles_and_fits_the_figure() -> void:
	var last_gap := -1
	for row in 5:
		corridor.advance(50.0 if row == 0 else 1600.0, player, rng)
		var tiles: Array[int] = []
		for shot in corridor.get_shots():
			if shot.position.x > corridor.get_view().end.x - 60.0:
				tiles.append(floori((shot.position.y - 1400.0) / 48.0))
		assert_eq(tiles.size(), 7)
		var gap := 0
		while gap in tiles:
			gap += 1
		assert_false(gap + 1 in tiles, "zwei Kacheln hoch")
		if last_gap >= 0:
			assert_lte(absi(gap - last_gap), 3)
		last_gap = gap


func test_a_page_hits_once_and_disappears() -> void:
	corridor.advance(50.0, player, rng)
	var shot := corridor.get_shots()[0]
	var count := corridor.get_shots().size()
	player.center = shot.position
	corridor.advance(1.0, player, rng)
	assert_eq(corridor.consume_hits(), 1)
	assert_eq(corridor.get_shots().size(), count - 1)


func test_the_patterns_follow_each_other_and_end() -> void:
	var kinds: Array[bool] = []
	_run(9.0)
	for shot in corridor.get_shots():
		kinds.append(shot.is_rune)
	assert_true(true in kinds, "Runenspirale ab 8 s")
	assert_eq(corridor.get_books().size(), 0)
	_run(4.5)
	assert_gt(corridor.get_books().size(), 0, "Bücherlawine ab 13 s")
	_run(13.0)
	assert_eq(corridor.get_books().size(), 0)
	_run(8.0)
	assert_eq(corridor.get_shots().size(), 0, "nach den Mustern kommt nichts mehr")


func test_a_book_hits_only_where_it_lands() -> void:
	_run(13.1)
	corridor.consume_hits()
	var book := corridor.get_books()[0]
	player.center = book.center
	var remaining := book.remaining_ms
	corridor.advance(remaining - 1.0, player, rng)
	assert_eq(corridor.consume_hits(), 0, "der Schatten schadet nicht")
	corridor.advance(1.0, player, rng)
	assert_eq(corridor.consume_hits(), 1)
