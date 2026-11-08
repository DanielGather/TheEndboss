extends GutTest

# Portiert aus `drawWarlockDebugHitboxes` und `drawObbOutline` (warlock.visuals.ts, TheIdle,
# PRD_Boss_Warlock_Sprites Abschnitt 7), ohne TS-Test (die Referenz hat keinen). Das Debug-Overlay
# zeigt alle Hitboxen als Umrisse: Kreis des Boss (grün), der Figur (türkis) und jeder Arkankugel
# (gelb); die Rechtecke von Feuerwand und Strahlen stehen in `test_warlock_boss_wall_view.gd` und
# `test_warlock_boss_beams_view.gd`. Das Modell (welche Umrisse, in welcher Farbe, aus welchen
# Punkten) ist hier geprüft; das Zeichnen selbst (`draw_polyline`) lässt sich ohne Fenster nicht
# rendern und steht auf der Checkliste. Die Formen kommen aus derselben Quelle wie die Kollision
# (`WarlockShapes`, die Angriffe), damit Bild und Treffer nie auseinanderlaufen.

const WarlockDebugOverlayScene = preload("res://src/features/boss_arena/warlock_debug_overlay.tscn")
const POINTS: int = WarlockDebugOverlay.POINTS_PER_CIRCLE
const START: Vector2 = WarlockBossFixture.START


func _visual() -> WarlockVisualConfig:
	return WarlockFixture.build_visual_config()


func _overlay(
	visual: WarlockVisualConfig = null, orb_hit_radius: float = 14.0
) -> WarlockDebugOverlay:
	var overlay := add_child_autofree(WarlockDebugOverlayScene.instantiate()) as WarlockDebugOverlay
	overlay.setup(visual if visual != null else _visual(), orb_hit_radius)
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


# --- Arkankugeln ---


## Ein Boss mit einer Arkankugel in der Luft (Takt 1 s, ohne Verzögerung am Freisetzungsbild).
func _boss_with_an_orb(player: CircleHitbox) -> WarlockBossState:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	var visual := _visual()
	visual.cast_sync_ability_to_release_frame = false
	var boss := WarlockBossFixture.build(gameplay, visual)
	_steps(boss, 10, player)
	return boss


func test_each_orb_has_a_yellow_circle_of_its_hit_radius() -> void:
	# Boss still, Kugel jede Sekunde: Nach 10 Schritten steht eine Kugel in der Luft, 38 vom Boss
	# entfernt auf dem Weg zur Figur rechts (Trefferradius 14).
	var player := CircleHitbox.create(Vector2(1700.0, 506.0), 18.0)
	var boss := _boss_with_an_orb(player)
	var overlay := _overlay()
	overlay.show_shapes(boss, player)

	var outlines := overlay.build_outlines()

	assert_eq(outlines.size(), 3)
	var orb := boss.get_attacks().orbs.get_orbs()[0]
	_assert_circle(outlines[2], orb.position, 14.0)
	assert_eq(outlines[2].color, _visual().debug_orb_color)


func test_the_orb_radius_is_a_parameter_of_the_overlay() -> void:
	var player := CircleHitbox.create(Vector2(1700.0, 506.0), 18.0)
	var boss := _boss_with_an_orb(player)
	var overlay := _overlay(null, 25.0)
	overlay.show_shapes(boss, player)

	_assert_circle(
		overlay.build_outlines()[2], boss.get_attacks().orbs.get_orbs()[0].position, 25.0
	)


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


func test_the_circle_points_go_around_the_circle() -> void:
	# Vier Punkte: rechts, unten, links, oben (die y-Achse zeigt nach unten).
	var points := WarlockDebugOverlay.get_circle_points(Vector2(200.0, 300.0), 40.0, 4)

	assert_eq(points.size(), 4)
	assert_almost_eq(points[0].x, 240.0, 0.001)
	assert_almost_eq(points[0].y, 300.0, 0.001)
	assert_almost_eq(points[1].x, 200.0, 0.001)
	assert_almost_eq(points[1].y, 340.0, 0.001)
	assert_almost_eq(points[2].x, 160.0, 0.001)
	assert_almost_eq(points[2].y, 300.0, 0.001)
	assert_almost_eq(points[3].x, 200.0, 0.001)
	assert_almost_eq(points[3].y, 260.0, 0.001)


func test_every_circle_point_has_the_radius_as_distance() -> void:
	for point in WarlockDebugOverlay.get_circle_points(Vector2(200.0, 300.0), 40.0, 32):
		assert_almost_eq(point.distance_to(Vector2(200.0, 300.0)), 40.0, 0.0001)


func test_the_line_width_comes_from_the_config() -> void:
	var visual := _visual()
	visual.debug_line_width_px = 5.0

	assert_eq(_overlay(visual).get_line_width(), 5.0)
