extends WarlockBossTestCase

# Zur Optik der Feuerwand gibt es keine Referenz in TheIdle (PRD Warlock-Mechaniken, Abschnitt 3):
# Die Szene zeigt, was die Domain entscheidet. Hier: Vorwarnung am Startrand, fahrende Wand an ihrem
# Ort, Kamerawackeln beim Losfahren, Debug-Rechtecke und Aufräumen beim Sieg. Der Boss steht still
# bei (900, 506) in Phase 2, die Wand (Abklingzeit 1 s) wird im 10. Schritt gezaubert, die
# Vorwarnung endet im 22. Schritt (dann steht die Wand außerhalb der Arena), die Figur steht weit
# weg.

var _far_player: CircleHitbox = CircleHitbox.create(Vector2(900.0, 900.0), 18.0)
var _shakes: Array[Vector2] = []


func before_each() -> void:
	_shakes = []


func _record_shake(shake_px: float, shake_ms: float) -> void:
	_shakes.append(Vector2(shake_px, shake_ms))


func _gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.cooldown_s = 1.0
	gameplay.wave.damage = 0.0
	return gameplay


func _build_wall_boss(gameplay: WarlockGameplayConfig = null) -> WarlockBoss:
	var boss := build_boss(gameplay if gameplay != null else _gameplay())
	boss.shake_requested.connect(_record_shake)
	boss.take_damage(40.0)
	steps(boss, 1, _far_player)
	return boss


func _view_of(boss: WarlockBoss) -> SweepWallView:
	return boss.get_node("%SweepWall") as SweepWallView


func test_nothing_is_shown_before_the_wall_is_cast() -> void:
	var boss := _build_wall_boss()

	steps(boss, 8, _far_player)

	assert_false(_view_of(boss).is_telegraph_visible())
	assert_false(_view_of(boss).is_wall_visible())


func test_the_telegraph_is_shown_during_the_warning() -> void:
	var boss := _build_wall_boss()

	steps(boss, 10, _far_player)

	assert_true(_view_of(boss).is_telegraph_visible())
	assert_false(_view_of(boss).is_wall_visible())


func test_the_wall_replaces_the_telegraph_when_it_starts() -> void:
	var boss := _build_wall_boss()

	steps(boss, 21, _far_player)

	assert_false(_view_of(boss).is_telegraph_visible())
	assert_true(_view_of(boss).is_wall_visible())


func test_the_body_sits_at_the_place_of_the_wall() -> void:
	var boss := _build_wall_boss()
	var wall := boss.get_state().get_sweep_wall_ability()
	steps(boss, 22, _far_player)

	steps(boss, 3, _far_player)

	var body := _view_of(boss).get_node("%Body") as TextureRect
	assert_almost_eq(body.position.x, wall.get_center_x() - 30.0, 0.001)
	assert_eq(body.size, Vector2(60.0, 1013.0))
	assert_eq(body.flip_h, wall.get_origin() == SweepWallAbility.Origin.RIGHT)


func test_the_edge_sits_at_the_front_of_the_wall() -> void:
	var boss := _build_wall_boss()
	var wall := boss.get_state().get_sweep_wall_ability()
	steps(boss, 25, _far_player)

	var edge := _view_of(boss).get_node("%Edge") as Line2D

	var direction := 1.0 if wall.get_origin() == SweepWallAbility.Origin.LEFT else -1.0
	assert_almost_eq(edge.position.x, wall.get_center_x() + direction * 30.0, 0.001)


func test_the_view_hides_again_when_the_wall_is_gone() -> void:
	var boss := _build_wall_boss()

	steps(boss, 50, _far_player)

	assert_false(_view_of(boss).is_telegraph_visible())
	assert_false(_view_of(boss).is_wall_visible())


func test_the_camera_shakes_once_when_the_wall_starts_to_move() -> void:
	var boss := _build_wall_boss()

	steps(boss, 20, _far_player)
	assert_eq(_shakes.size(), 0, "noch Vorwarnung")

	steps(boss, 1, _far_player)
	steps(boss, 10, _far_player)

	assert_eq(_shakes, [Vector2(3.0, 200.0)] as Array[Vector2])


func test_without_the_shader_the_body_uses_a_plain_additive_material() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.use_shader = false
	var boss := _build_wall_boss(gameplay)

	steps(boss, 25, _far_player)

	var body := _view_of(boss).get_node("%Body") as TextureRect
	assert_true(body.material is CanvasItemMaterial)
	assert_true(_view_of(boss).is_wall_visible())


func test_with_the_shader_the_body_uses_the_wall_shader_with_the_direction() -> void:
	var boss := _build_wall_boss()
	var wall := boss.get_state().get_sweep_wall_ability()

	steps(boss, 25, _far_player)

	var body := _view_of(boss).get_node("%Body") as TextureRect
	var shader_material := body.material as ShaderMaterial
	var expected := 1.0 if wall.get_origin() == SweepWallAbility.Origin.LEFT else -1.0
	assert_not_null(shader_material)
	assert_eq(shader_material.get_shader_parameter(&"direction"), expected)


func test_the_defeat_hides_the_wall() -> void:
	var boss := _build_wall_boss()
	steps(boss, 25, _far_player)
	assert_true(_view_of(boss).is_wall_visible())

	boss.take_damage(1000.0)

	assert_false(_view_of(boss).is_wall_visible())
	assert_false(_view_of(boss).is_telegraph_visible())


func _count_outlines_with_color(outlines: Array[DebugOutline], color: Color) -> int:
	var count := 0
	for outline in outlines:
		count += 1 if outline.color == color else 0
	return count


func test_the_debug_overlay_outlines_the_wall_and_its_swept_area() -> void:
	var boss := _build_wall_boss()
	steps(boss, 25, _far_player)
	var overlay := boss.get_node("%DebugOverlay") as WarlockDebugOverlay
	overlay.show_shapes(boss.get_state(), _far_player, ARENA_SIZE)

	var outlines := overlay.build_outlines()
	var visual := boss.visual_config

	assert_eq(_count_outlines_with_color(outlines, visual.debug_wall_color), 1)
	assert_eq(_count_outlines_with_color(outlines, visual.debug_swept_color), 1)
	var wall_box := boss.get_state().get_sweep_wall_ability().get_wall_box(ARENA_SIZE)
	for outline in outlines:
		if outline.color == visual.debug_wall_color:
			assert_eq(outline.points.size(), 4)
			assert_almost_eq(
				outline.points[0].y, wall_box.center.y - wall_box.half_length_px, 0.001
			)


func test_the_debug_overlay_shows_no_wall_while_none_runs() -> void:
	var boss := _build_wall_boss()
	steps(boss, 5, _far_player)
	var overlay := boss.get_node("%DebugOverlay") as WarlockDebugOverlay
	overlay.show_shapes(boss.get_state(), _far_player, ARENA_SIZE)

	var outlines := overlay.build_outlines()

	assert_eq(_count_outlines_with_color(outlines, boss.visual_config.debug_wall_color), 0)
	assert_eq(_count_outlines_with_color(outlines, boss.visual_config.debug_swept_color), 0)
