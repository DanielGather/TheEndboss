extends GutTest

# Portiert aus `drawWarlockDebugHitboxes`, `drawObbOutline` und `drawEllipseOutline`
# (warlock.visuals.ts, TheIdle, PRD_Boss_Warlock_Sprites Abschnitt 7), ohne TS-Test (die Referenz
# hat keinen). Das Debug-Overlay zeigt alle Hitboxen als Umrisse: Kreis des Boss (grün), der Figur
# (türkis) und jedes Geschosses (gelb), das Rechteck jeder Welle (violett) und die Ellipse jeder
# Säule in Warnung (gelb) oder Schaden (rot). Das Modell (welche Umrisse, in welcher Farbe, aus
# welchen Punkten) ist hier geprüft; das Zeichnen selbst (`draw_polyline`) lässt sich ohne Fenster
# nicht rendern und steht auf der Checkliste. Die Formen kommen aus derselben Quelle wie die
# Kollision (`WarlockShapes`, die Fähigkeiten), damit Bild und Treffer nie auseinanderlaufen.

const WarlockDebugOverlayScene = preload("res://src/features/boss_arena/warlock_debug_overlay.tscn")
const POINTS: int = WarlockDebugOverlay.POINTS_PER_CIRCLE
const START: Vector2 = WarlockBossFixture.START


func _visual() -> WarlockVisualConfig:
	return WarlockFixture.build_visual_config()


func _overlay(
	visual: WarlockVisualConfig = null, bolt_hit_radius: float = 10.0
) -> WarlockDebugOverlay:
	var overlay := add_child_autofree(WarlockDebugOverlayScene.instantiate()) as WarlockDebugOverlay
	overlay.setup(visual if visual != null else _visual(), bolt_hit_radius)
	return overlay


func _quiet_boss() -> WarlockBossState:
	return WarlockBossFixture.build(WarlockBossFixture.quiet_gameplay_config())


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> void:
	for step in count:
		WarlockBossFixture.step(boss, 100.0, player)


func _player() -> CircleHitbox:
	return CircleHitbox.create(Vector2(300.0, 800.0), 18.0)


func _colors_of(outlines: Array[DebugOutline]) -> Array[Color]:
	var colors: Array[Color] = []
	for outline in outlines:
		colors.append(outline.color)
	return colors


func _assert_circle(outline: DebugOutline, center: Vector2, radius: float) -> void:
	assert_eq(outline.points.size(), POINTS)
	for point in outline.points:
		assert_almost_eq(point.distance_to(center), radius, 0.01)


# --- Wann es etwas zu zeigen gibt ---


func test_without_a_boss_there_is_nothing_to_outline() -> void:
	assert_eq(_overlay().build_outlines().size(), 0)


func test_a_fresh_boss_and_the_player_have_one_circle_each() -> void:
	var overlay := _overlay()

	overlay.show_shapes(_quiet_boss(), _player())

	var outlines := overlay.build_outlines()
	assert_eq(outlines.size(), 2)
	_assert_circle(outlines[0], START, 55.0)
	_assert_circle(outlines[1], Vector2(300.0, 800.0), 18.0)


func test_the_colors_of_boss_and_player_come_from_the_config() -> void:
	var overlay := _overlay()
	overlay.show_shapes(_quiet_boss(), _player())

	var outlines := overlay.build_outlines()

	assert_eq(outlines[0].color, _visual().debug_boss_color)
	assert_eq(outlines[1].color, _visual().debug_player_color)


func test_changed_colors_are_used() -> void:
	var visual := _visual()
	visual.debug_boss_color = Color(1.0, 0.0, 0.0, 1.0)
	visual.debug_player_color = Color(0.0, 0.0, 1.0, 1.0)
	var overlay := _overlay(visual)
	overlay.show_shapes(_quiet_boss(), _player())

	var outlines := overlay.build_outlines()

	assert_eq(outlines[0].color, Color(1.0, 0.0, 0.0, 1.0))
	assert_eq(outlines[1].color, Color(0.0, 0.0, 1.0, 1.0))


func test_the_boss_circle_follows_the_hitbox_of_the_boss() -> void:
	# Hitbox-Radius 20 mal Skalierung 5 = 100 (die Kollision benutzt dieselbe Zahl).
	var visual := _visual()
	visual.hitbox_radius_px = 20.0
	var boss := WarlockBossFixture.build(WarlockBossFixture.quiet_gameplay_config(), visual)
	var overlay := _overlay(visual)
	overlay.show_shapes(boss, _player())

	_assert_circle(overlay.build_outlines()[0], START, 100.0)


func test_the_outlines_follow_the_boss_when_the_shapes_are_shown_again() -> void:
	var overlay := _overlay()
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config())
	overlay.show_shapes(boss, _player())
	WarlockBossFixture.step(boss, 1000.0)

	overlay.show_shapes(boss, _player())

	_assert_circle(overlay.build_outlines()[0], boss.get_position(), 55.0)


# --- Geschosse ---


func test_each_bolt_has_a_yellow_circle_of_its_hit_radius() -> void:
	# Boss still, Schuss jede Sekunde: Nach 10 Schritten steht ein Geschoss in der Luft, 55 vom Boss
	# entfernt auf dem Weg zur Figur rechts (Trefferradius 10).
	var boss := WarlockBossFixture.build(WarlockBossFixture.still_gameplay_config())
	var player := CircleHitbox.create(Vector2(1700.0, 506.0), 18.0)
	_steps(boss, 10, player)
	var overlay := _overlay()
	overlay.show_shapes(boss, player)

	var outlines := overlay.build_outlines()

	assert_eq(outlines.size(), 3)
	var bolt := boss.get_bolt_ability().get_bolts()[0]
	_assert_circle(outlines[2], bolt.position, 10.0)
	assert_eq(outlines[2].color, _visual().debug_projectile_color)


func test_the_bolt_radius_is_a_parameter_of_the_overlay() -> void:
	var boss := WarlockBossFixture.build(WarlockBossFixture.still_gameplay_config())
	var player := CircleHitbox.create(Vector2(1700.0, 506.0), 18.0)
	_steps(boss, 10, player)
	var overlay := _overlay(null, 25.0)
	overlay.show_shapes(boss, player)

	_assert_circle(
		overlay.build_outlines()[2], boss.get_bolt_ability().get_bolts()[0].position, 25.0
	)


# --- Wellen ---


func test_each_wave_has_a_violet_rectangle_of_its_hit_box() -> void:
	var boss := _quiet_boss()
	boss.take_damage(30.0)
	var player := CircleHitbox.create(Vector2(1700.0, 506.0), 18.0)
	_steps(boss, 1, player)
	var overlay := _overlay()
	overlay.show_shapes(boss, player)

	var outlines := overlay.build_outlines()

	assert_eq(outlines.size(), 3)
	var box := boss.get_wave_ability().get_box_of(boss.get_wave_ability().get_waves()[0])
	assert_eq(outlines[2].points, WarlockDebugOverlay.get_obb_corners(box))
	assert_eq(outlines[2].color, _visual().debug_wave_color)
	assert_eq(outlines[2].points.size(), 4)


# --- Säulen ---


func test_a_warning_pillar_has_a_yellow_ellipse_and_an_active_one_a_red_one() -> void:
	# Phase 3, erste Säule: im 1. Schritt in der Warnung; nach 10 Schritten ist sie aktiv.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.pillars.zone_count = 1
	gameplay.wave.damage = 0.0
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(75.0)
	_steps(boss, 1)
	var overlay := _overlay()
	overlay.show_shapes(boss, _player())
	var warning_outlines := overlay.build_outlines()
	var zone := boss.get_pillar_ability().get_zones()[0]

	var pillar_outline := warning_outlines[warning_outlines.size() - 1]

	assert_eq(pillar_outline.color, _visual().debug_pillar_warning_color)
	assert_eq(
		pillar_outline.points,
		WarlockDebugOverlay.get_ellipse_points(
			boss.get_pillar_ability().get_ellipse_of(zone), POINTS
		)
	)

	_steps(boss, 9)
	overlay.show_shapes(boss, _player())
	var active_outlines := overlay.build_outlines()
	assert_eq(
		active_outlines[active_outlines.size() - 1].color, _visual().debug_pillar_damage_color
	)


func test_a_fading_pillar_has_no_outline() -> void:
	# Das Ausklingen hat keinen Schaden und keine Hitbox: Nach dem Ende der Säule bleibt nur der
	# Boss und die Figur (und evtl. Wellen), keine Ellipse.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.pillars.zone_count = 1
	gameplay.pillars.spawn_interval_s = 100000.0
	gameplay.pillars.warning_duration_s = 0.1
	gameplay.pillars.active_duration_s = 0.1
	gameplay.wave.interval_s = 100000.0
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(75.0)
	for step in 4:
		WarlockBossFixture.step(boss, 50.0)
	assert_eq(boss.get_pillar_ability().get_fade_outs().size(), 1)
	var overlay := _overlay()
	overlay.show_shapes(boss, _player())

	var outlines := overlay.build_outlines()

	# Boss, Figur und die eine Welle von Phase 3 (Phase 2 übersprungen); kein Umriss für das
	# Ausklingen.
	assert_eq(outlines.size(), 3)
	assert_false(_colors_of(outlines).has(_visual().debug_pillar_warning_color))
	assert_false(_colors_of(outlines).has(_visual().debug_pillar_damage_color))


func test_the_order_is_boss_player_bolts_waves_pillars() -> void:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.bolt.min_interval_s = 0.1
	gameplay.bolt.max_interval_s = 0.1
	gameplay.pillars.zone_count = 1
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(75.0)
	var player := CircleHitbox.create(Vector2(1700.0, 506.0), 18.0)
	_steps(boss, 1, player)
	var overlay := _overlay()
	overlay.show_shapes(boss, player)

	var colors := _colors_of(overlay.build_outlines())

	var visual := _visual()
	assert_eq(colors[0], visual.debug_boss_color)
	assert_eq(colors[1], visual.debug_player_color)
	assert_eq(colors[2], visual.debug_projectile_color)
	assert_eq(colors[3], visual.debug_wave_color)
	assert_eq(colors[4], visual.debug_pillar_warning_color)
	assert_eq(colors.size(), 5)


# --- Hilfsformen ---


func test_the_corners_of_an_upright_box_are_the_four_corners_in_order() -> void:
	# Mitte (100, 100), halbe Dicke 5, halbe Länge 25: (-5,-25), (5,-25), (5,25), (-5,25) lokal.
	var box := ObbShape.create(Vector2(100.0, 100.0), 0.0, 5.0, 25.0)

	var corners := WarlockDebugOverlay.get_obb_corners(box)

	assert_eq(corners.size(), 4)
	assert_eq(corners[0], Vector2(95.0, 75.0))
	assert_eq(corners[1], Vector2(105.0, 75.0))
	assert_eq(corners[2], Vector2(105.0, 125.0))
	assert_eq(corners[3], Vector2(95.0, 125.0))


func test_the_corners_of_a_turned_box_turn_around_its_center() -> void:
	# Um 90° gedreht: lokal (x, y) wird zu (-y, x): (-5,-25) -> (25,-5) usw.
	var box := ObbShape.create(Vector2(100.0, 100.0), PI / 2.0, 5.0, 25.0)

	var corners := WarlockDebugOverlay.get_obb_corners(box)

	assert_almost_eq(corners[0].x, 125.0, 0.001)
	assert_almost_eq(corners[0].y, 95.0, 0.001)
	assert_almost_eq(corners[1].x, 125.0, 0.001)
	assert_almost_eq(corners[1].y, 105.0, 0.001)
	assert_almost_eq(corners[2].x, 75.0, 0.001)
	assert_almost_eq(corners[2].y, 105.0, 0.001)
	assert_almost_eq(corners[3].x, 75.0, 0.001)
	assert_almost_eq(corners[3].y, 95.0, 0.001)


func test_the_ellipse_points_go_around_the_ellipse() -> void:
	# Vier Punkte: rechts, unten, links, oben (die y-Achse zeigt nach unten).
	var ellipse := EllipseShape.create(Vector2(200.0, 300.0), 42.0, 15.0)

	var points := WarlockDebugOverlay.get_ellipse_points(ellipse, 4)

	assert_eq(points.size(), 4)
	assert_almost_eq(points[0].x, 242.0, 0.001)
	assert_almost_eq(points[0].y, 300.0, 0.001)
	assert_almost_eq(points[1].x, 200.0, 0.001)
	assert_almost_eq(points[1].y, 315.0, 0.001)
	assert_almost_eq(points[2].x, 158.0, 0.001)
	assert_almost_eq(points[2].y, 300.0, 0.001)
	assert_almost_eq(points[3].x, 200.0, 0.001)
	assert_almost_eq(points[3].y, 285.0, 0.001)


func test_every_ellipse_point_lies_on_the_ellipse() -> void:
	var ellipse := EllipseShape.create(Vector2(200.0, 300.0), 42.0, 15.0)

	for point in WarlockDebugOverlay.get_ellipse_points(ellipse, 32):
		var normalized := pow((point.x - 200.0) / 42.0, 2.0) + pow((point.y - 300.0) / 15.0, 2.0)
		assert_almost_eq(normalized, 1.0, 0.0001)


func test_the_line_width_comes_from_the_config() -> void:
	var visual := _visual()
	visual.debug_line_width_px = 5.0

	assert_eq(_overlay(visual).get_line_width(), 5.0)
