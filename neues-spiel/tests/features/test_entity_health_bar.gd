extends GutTest

# Portiert aus entityHealthBar.visuals.ts (`updateEntityHealthBar`, TheIdle), ohne TS-Test (die
# Referenz hat keinen): eine dezente Leiste, die über einer Figur schwebt, zentriert über der
# Körpermitte, mit Breite, Höhe, Abstand nach oben und Ecken aus der Config, gefüllt zum Bruchteil
# des Lebens (begrenzt auf 0 bis 1, denn die Aufrufer geben `hp / maxHp` roh). Die Geometrie ist in
# Rechtecken lesbar und hier geprüft; das Zeichnen selbst (`draw_style_box`) lässt sich ohne Fenster
# nicht rendern und steht auf der Checkliste (Bild von `tools/screenshot.gd`).
#
# Zahlen des Warlock: Breite 70, Höhe 7, Abstand 100 (die Leiste sitzt von y = -100 bis -93 über der
# Körpermitte); der Spieler: 50, 6, 50.

const EntityHealthBarScene = preload("res://src/features/boss_arena/entity_health_bar.tscn")


func _config(width: float = 70.0, height: float = 7.0, offset_y: float = 100.0) -> HealthBarConfig:
	var config := HealthBarConfig.new()
	config.width = width
	config.height = height
	config.offset_y = offset_y
	return config


func _bar(config: HealthBarConfig = null) -> EntityHealthBar:
	var bar := add_child_autofree(EntityHealthBarScene.instantiate()) as EntityHealthBar
	bar.setup(config if config != null else _config())
	return bar


func test_a_new_bar_is_full() -> void:
	var bar := _bar()

	assert_eq(bar.get_fraction(), 1.0)
	assert_eq(bar.get_fill_rect().size.x, 70.0)


func test_the_bar_hangs_centered_above_the_body_center() -> void:
	# Links = -Breite / 2, oben = -Abstand.
	var bar_rect := _bar().get_bar_rect()

	assert_eq(bar_rect.position, Vector2(-35.0, -100.0))
	assert_eq(bar_rect.size, Vector2(70.0, 7.0))


func test_the_geometry_follows_the_config() -> void:
	# Spieler: Breite 50, Höhe 6, Abstand 50.
	var bar_rect := _bar(_config(50.0, 6.0, 50.0)).get_bar_rect()

	assert_eq(bar_rect.position, Vector2(-25.0, -50.0))
	assert_eq(bar_rect.size, Vector2(50.0, 6.0))


func test_the_fill_is_the_fraction_of_the_width_from_the_left() -> void:
	var bar := _bar()

	bar.show_fraction(0.5)

	var fill_rect := bar.get_fill_rect()
	assert_eq(fill_rect.position, Vector2(-35.0, -100.0), "die Füllung beginnt links")
	assert_eq(fill_rect.size, Vector2(35.0, 7.0))


func test_a_quarter_and_three_quarters_fill_that_much() -> void:
	var bar := _bar()

	bar.show_fraction(0.25)
	assert_almost_eq(bar.get_fill_rect().size.x, 17.5, 0.0001)

	bar.show_fraction(0.75)
	assert_almost_eq(bar.get_fill_rect().size.x, 52.5, 0.0001)


func test_an_empty_bar_has_no_fill() -> void:
	var bar := _bar()

	bar.show_fraction(0.0)

	assert_eq(bar.get_fill_rect().size.x, 0.0)
	assert_false(bar.has_fill())


func test_a_bar_with_life_has_a_fill() -> void:
	var bar := _bar()

	bar.show_fraction(0.01)

	assert_true(bar.has_fill())


func test_a_fraction_below_zero_or_above_one_is_clamped() -> void:
	var bar := _bar()

	bar.show_fraction(-0.5)
	assert_eq(bar.get_fraction(), 0.0)
	assert_eq(bar.get_fill_rect().size.x, 0.0)

	bar.show_fraction(1.5)
	assert_eq(bar.get_fraction(), 1.0)
	assert_eq(bar.get_fill_rect().size.x, 70.0)


func test_the_fraction_is_kept_when_the_config_is_set_again() -> void:
	var bar := _bar()
	bar.show_fraction(0.5)

	bar.setup(_config(100.0, 7.0, 100.0))

	assert_eq(bar.get_fraction(), 0.5)
	assert_eq(bar.get_fill_rect().size.x, 50.0)


func test_the_corner_radius_of_the_config_is_read_when_drawing() -> void:
	var config := _config()
	config.corner_radius = 4.0
	var bar := _bar(config)

	assert_eq(bar.get_corner_radius(), 4)


func test_a_bar_without_a_config_is_not_a_problem_until_it_is_used() -> void:
	var bar := add_child_autofree(EntityHealthBarScene.instantiate()) as EntityHealthBar

	bar.show_fraction(0.5)

	assert_eq(bar.get_fraction(), 0.5)
	assert_false(bar.has_config())


func test_show_health_sets_the_fraction_and_the_text() -> void:
	var config := _config()
	config.shows_value = true
	var bar := _bar(config)

	bar.show_health(30.0, 120.0)

	assert_eq(bar.get_fraction(), 0.25)
	assert_eq(bar.get_value_text(), "30 / 120")
	assert_true(bar.has_value())


func test_the_text_rounds_the_life_up_so_a_living_target_never_shows_zero() -> void:
	var bar := _bar()

	bar.show_health(0.2, 100.0)
	assert_eq(bar.get_value_text(), "1 / 100")

	bar.show_health(-5.0, 100.0)
	assert_eq(bar.get_value_text(), "0 / 100")


func test_a_config_without_shows_value_draws_no_number() -> void:
	var bar := _bar()

	bar.show_health(50.0, 100.0)

	assert_false(bar.has_value())


func test_a_max_life_of_zero_shows_an_empty_bar() -> void:
	var bar := _bar()

	bar.show_health(0.0, 0.0)

	assert_eq(bar.get_fraction(), 0.0)
