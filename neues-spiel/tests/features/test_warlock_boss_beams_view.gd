extends WarlockBossTestCase

# Zur Optik des Strahlenkreuzes gibt es keine Referenz in TheIdle (PRD Warlock-Mechaniken, Abschnitt
# 4): Die Szene zeigt, was die Domain entscheidet. Hier: Teleport (Körper blendet aus und ein,
# Partikel an den richtigen Orten), Bodenkreis, Linien der Vorwarnung, Strahlen in den Winkeln der
# Domain, Verblassen, Debug-Umrisse und Aufräumen. Der Boss steht still bei (900, 506) in Phase 2,
# das Strahlenkreuz (Abklingzeit 1 s, Startwinkel 0, Uhrzeigersinn) beginnt im 10. Schritt:
# Ausblenden bis Schritt 13, Bodenkreis bis 19, Erscheinen ab 20, Vorwarnung ab 23, Drehen ab 33,
# Verblassen ab 93, vorbei in 96. Die Figur steht weit weg.

var _far_player: CircleHitbox = CircleHitbox.create(Vector2(100.0, 100.0), 18.0)
var _step_count: int = 0


func before_each() -> void:
	_step_count = 0


func _gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.cooldown_s = 1.0
	gameplay.rotating_beams.randomize_start_angle = false
	gameplay.rotating_beams.random_direction = false
	gameplay.wave.damage = 0.0
	return gameplay


func _build_beams_boss() -> WarlockBoss:
	var boss := build_boss(_gameplay())
	boss.take_damage(40.0)
	return boss


## Läuft bis zu diesem Schritt (gezählt ab dem ersten Schritt des Tests).
func _run_to(boss: WarlockBoss, target_step: int) -> void:
	while _step_count < target_step:
		step(boss, _far_player)
		_step_count += 1


func _view_of(boss: WarlockBoss) -> RotatingBeamsView:
	return boss.get_node("%RotatingBeams") as RotatingBeamsView


func _count_outlines_with_color(outlines: Array[DebugOutline], color: Color) -> int:
	var count := 0
	for outline in outlines:
		count += 1 if outline.color == color else 0
	return count


func test_nothing_is_shown_before_the_cast() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 9)

	assert_false(_view_of(boss).are_beams_visible())
	assert_false(_view_of(boss).are_telegraph_lines_visible())
	assert_false(_view_of(boss).is_marker_visible())
	assert_eq(body_of(boss).modulate, Color.WHITE)


func test_the_body_fades_out_during_the_teleport() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 12)

	assert_almost_eq(body_of(boss).modulate.a, 0.5, 0.0001)


func test_the_body_and_the_bar_are_gone_while_the_circle_glows() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 15)

	assert_eq(body_of(boss).modulate.a, 0.0)
	assert_false((boss.get_node("%HealthBar") as EntityHealthBar).visible)
	assert_true(_view_of(boss).is_marker_visible())


func test_the_body_fades_in_and_the_bar_comes_back_on_arrival() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 21)

	assert_almost_eq(body_of(boss).modulate.a, 1.0 / 3.0, 0.0001)
	assert_true((boss.get_node("%HealthBar") as EntityHealthBar).visible)


func test_the_teleport_bursts_appear_where_the_boss_leaves_and_arrives() -> void:
	var boss := _build_beams_boss()
	var burst := boss.get_node("%RotatingBeams/%Burst") as GPUParticles2D

	_run_to(boss, 10)
	assert_eq(burst.position, WarlockBossTestCase.START, "am alten Ort")

	_run_to(boss, 20)
	assert_eq(burst.position, Vector2(900.0, 506.5), "in der Mitte")


func test_the_warning_shows_thin_lines_at_the_start_angles() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 25)

	var view := _view_of(boss)
	assert_true(view.are_telegraph_lines_visible())
	assert_false(view.are_beams_visible())
	assert_gt(view.get_beam_points(0)[1].x, 1000.0)
	assert_almost_eq(view.get_beam_points(0)[1].y, 0.0, 0.01)
	assert_almost_eq(view.get_beam_points(1)[1].x, 0.0, 0.01)
	assert_gt(view.get_beam_points(1)[1].y, 1000.0)


func test_the_beams_follow_the_angles_of_the_domain_while_they_turn() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 60)

	var view := _view_of(boss)
	var beams := boss.get_state().get_rotating_beams_ability()
	assert_true(view.are_beams_visible())
	assert_false(view.are_telegraph_lines_visible())
	for beam_index in 4:
		var tip := view.get_beam_points(beam_index)[1]
		assert_almost_eq(tip.angle(), wrapf(beams.get_beam_angles()[beam_index], -PI, PI), 0.001)


func test_the_beams_sit_on_the_boss_and_reach_beyond_the_arena() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 40)

	var beams_node := boss.get_node("%RotatingBeams/%Beams") as Node2D
	assert_eq(beams_node.position, Vector2(900.0, 506.5))
	assert_gt(_view_of(boss).get_beam_points(0)[1].length(), 1032.0)


func test_the_beams_fade_when_they_end() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 94)

	# Pro Strahl liegen vier Knoten im Behälter: Linie der Vorwarnung, Glühen, Kern, Funken.
	var core := boss.get_node("%RotatingBeams/%Beams").get_child(2) as Line2D
	assert_true(core.visible)
	assert_lt(core.modulate.a, 1.0)
	assert_gt(core.modulate.a, 0.0)


func test_everything_is_gone_after_the_beams() -> void:
	var boss := _build_beams_boss()

	_run_to(boss, 97)

	assert_false(_view_of(boss).are_beams_visible())
	assert_false(_view_of(boss).are_telegraph_lines_visible())
	assert_false(_view_of(boss).is_marker_visible())
	assert_eq(body_of(boss).modulate, Color.WHITE)


func test_the_defeat_hides_the_beams() -> void:
	var boss := _build_beams_boss()
	_run_to(boss, 40)
	assert_true(_view_of(boss).are_beams_visible())

	boss.take_damage(1000.0)

	assert_false(_view_of(boss).are_beams_visible())


func test_the_debug_overlay_outlines_the_beams_and_the_safe_radius_while_they_turn() -> void:
	var boss := _build_beams_boss()
	_run_to(boss, 40)
	var overlay := boss.get_node("%DebugOverlay") as WarlockDebugOverlay
	overlay.show_shapes(boss.get_state(), _far_player, ARENA_SIZE)

	var outlines := overlay.build_outlines()
	var visual := boss.visual_config

	assert_eq(_count_outlines_with_color(outlines, visual.debug_beam_color), 4)
	assert_eq(_count_outlines_with_color(outlines, visual.debug_safe_radius_color), 1)
	for outline in outlines:
		if outline.color == visual.debug_safe_radius_color:
			for point in outline.points:
				assert_almost_eq(point.distance_to(Vector2(900.0, 506.5)), 40.0, 0.01)


func test_the_debug_overlay_shows_no_beams_during_the_warning() -> void:
	var boss := _build_beams_boss()
	_run_to(boss, 28)
	var overlay := boss.get_node("%DebugOverlay") as WarlockDebugOverlay
	overlay.show_shapes(boss.get_state(), _far_player, ARENA_SIZE)

	var outlines := overlay.build_outlines()

	assert_eq(_count_outlines_with_color(outlines, boss.visual_config.debug_beam_color), 0)
