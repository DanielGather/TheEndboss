extends GutTest

# Neu (PRD Damage-Meter A6 „DPS-Verlauf“, Etappe 7): Die reine Rechnung hinter dem Diagramm:
# Strichart entlang der ganzen Linie (die Phase läuft über die Knicke weiter, sonst sähe eine Linie
# aus kurzen Stücken durchgezogen aus), Namen am Linienende ohne Überlappung, runde Obergrenze der
# Werte-Achse und ein Zeitschritt, der höchstens so viele Marken gibt wie erlaubt.

const STEPS: PackedFloat32Array = [5.0, 10.0, 15.0, 30.0, 60.0, 120.0, 300.0, 600.0]


func test_a_line_without_dash_stays_one_piece() -> void:
	var points := PackedVector2Array([Vector2(0, 0), Vector2(10, 5), Vector2(20, 0)])

	assert_eq(DamageChartPath.dash_segments(points, 0.0, 4.0), [points])


func test_dashes_carry_their_phase_across_the_corners() -> void:
	var points := PackedVector2Array([Vector2(0, 0), Vector2(6, 0), Vector2(12, 0), Vector2(18, 0)])

	var segments := DamageChartPath.dash_segments(points, 4.0, 4.0)

	assert_eq(
		segments,
		[
			PackedVector2Array([Vector2(0, 0), Vector2(4, 0)]),
			PackedVector2Array([Vector2(8, 0), Vector2(12, 0)]),
			PackedVector2Array([Vector2(16, 0), Vector2(18, 0)]),
		]
	)


func test_labels_close_together_are_pushed_apart_and_keep_their_order() -> void:
	var spread := DamageChartPath.spread_labels(
		PackedFloat32Array([105.0, 100.0, 300.0]), 18.0, 0.0, 400.0
	)

	assert_eq(spread, PackedFloat32Array([118.0, 100.0, 300.0]))


func test_labels_at_the_bottom_are_pushed_up_into_the_plot() -> void:
	var spread := DamageChartPath.spread_labels(
		PackedFloat32Array([395.0, 400.0]), 18.0, 0.0, 400.0
	)

	assert_eq(spread, PackedFloat32Array([382.0, 400.0]))


func test_the_value_axis_ends_on_a_round_number() -> void:
	assert_eq(DamageChartPath.nice_ceiling(0.0), 1.0)
	assert_eq(DamageChartPath.nice_ceiling(87.0), 100.0)
	assert_eq(DamageChartPath.nice_ceiling(1617.0), 2000.0)
	assert_eq(DamageChartPath.nice_ceiling(2400.0), 4000.0)
	assert_eq(DamageChartPath.nice_ceiling(5100.0), 6000.0)
	assert_eq(DamageChartPath.nice_ceiling(3.0), 4.0)


func test_the_time_step_gives_at_most_the_allowed_ticks() -> void:
	assert_eq(DamageChartPath.pick_time_step(754.0, STEPS, 7), 120.0)
	assert_eq(DamageChartPath.pick_time_step(60.0, STEPS, 7), 10.0)
	assert_eq(DamageChartPath.pick_time_step(20.0, STEPS, 7), 5.0)
	# Länger als der größte Schritt erlaubt: ganze Minuten, wieder höchstens 7 Marken.
	assert_eq(DamageChartPath.pick_time_step(7200.0, STEPS, 7), 1200.0)
