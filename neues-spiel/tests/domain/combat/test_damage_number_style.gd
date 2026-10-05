extends GutTest

# Portiert aus `damageNumberAlpha` in damageNumbers.ts (TheIdle): die Deckkraft einer Schadenszahl:
# bis `fadeStartFraction` der Anzeigedauer voll sichtbar, danach linear bis 0. Die Referenz-Tests
# dazu (damageNumbers.test.ts) gehören zum Effekt-System der Phase 9; hier steht die Regel der
# einfachen Anzeige der Phase 7b. Erwartet wird von Hand gerechnet: Dauer 1000 ms, Ausblenden ab
# 0,3 (300 ms), die letzten 700 ms laufen von 1 auf 0.


func _style(fade_start: float) -> DamageNumberStyle:
	return DamageNumberStyle.create(Color.WHITE, 28, 1000.0, fade_start)


func test_a_new_number_is_fully_visible() -> void:
	assert_eq(_style(0.3).get_alpha(0.0), 1.0)


func test_it_stays_fully_visible_until_the_fade_starts() -> void:
	assert_eq(_style(0.3).get_alpha(299.0), 1.0)
	assert_eq(_style(0.3).get_alpha(300.0), 1.0)


func test_after_the_fade_start_it_fades_out_linearly() -> void:
	# Mitte der Ausblendzeit (300 bis 1000 = 650 ms): halbe Deckkraft.
	assert_almost_eq(_style(0.3).get_alpha(650.0), 0.5, 0.0001)
	# Ein Viertel der Ausblendzeit (475 ms): drei Viertel.
	assert_almost_eq(_style(0.3).get_alpha(475.0), 0.75, 0.0001)


func test_at_the_end_it_is_gone_and_stays_gone() -> void:
	assert_eq(_style(0.3).get_alpha(1000.0), 0.0)
	assert_eq(_style(0.3).get_alpha(5000.0), 0.0)


func test_a_fade_start_of_zero_fades_from_the_beginning() -> void:
	assert_eq(_style(0.0).get_alpha(0.0), 1.0)
	assert_almost_eq(_style(0.0).get_alpha(500.0), 0.5, 0.0001)


func test_a_later_fade_start_keeps_the_number_visible_longer() -> void:
	# Bei 700 ms: Start 0,3 hat 57 % der Ausblendzeit hinter sich, Start 0,55 erst 33 %.
	assert_gt(_style(0.55).get_alpha(700.0), _style(0.3).get_alpha(700.0))


func test_a_negative_age_counts_as_new() -> void:
	assert_eq(_style(0.3).get_alpha(-50.0), 1.0)


func test_the_progress_is_the_age_over_the_duration_between_0_and_1() -> void:
	assert_eq(_style(0.3).get_progress(0.0), 0.0)
	assert_eq(_style(0.3).get_progress(250.0), 0.25)
	assert_eq(_style(0.3).get_progress(1000.0), 1.0)
	assert_eq(_style(0.3).get_progress(2500.0), 1.0)
	assert_eq(_style(0.3).get_progress(-10.0), 0.0)
