extends GutTest

# Portiert aus `EffectsManager.damageNumber` und `BossGame.showDamageNumber` (TheIdle), in der
# einfachen Form der Phase 7b (die Politur kommt in Phase 9): Eine Schadenszahl erscheint über der
# Einschlagstelle, steigt, blendet aus und räumt sich auf. Ein Krit ist größer, gelb und länger
# sichtbar. Die Referenz hat dazu keinen Test, alle Tests sind neu. Erwartet wird von Hand gerechnet
# mit den Werten der `DamageNumberConfig`: Startpunkt 30 über dem Treffer, Aufstieg 44; normal
# 750 ms (voll bis 225 ms), Krit 1000 ms (voll bis 550 ms).

const DamageNumberScene = preload("res://src/features/boss_arena/damage_number.tscn")
const HIT_POSITION: Vector2 = Vector2(500.0, 400.0)


func _number_for(damage: float, is_crit: bool) -> DamageNumber:
	var number := DamageNumberScene.instantiate() as DamageNumber
	number.show_hit(HIT_POSITION, DamageRoll.create(damage, is_crit))
	return add_child_autofree(number) as DamageNumber


func _label_of(number: DamageNumber) -> Label:
	return number.get_node("%Label") as Label


# Text, Stil und Start


func test_it_shows_the_damage_as_text() -> void:
	assert_eq(_label_of(_number_for(22.0, false)).text, "22,00")
	assert_eq(_label_of(_number_for(1.1, false)).text, "1,10")
	assert_eq(_label_of(_number_for(12.346, false)).text, "12,35")


func test_a_normal_hit_is_white_and_28_pixels_high() -> void:
	var label := _label_of(_number_for(5.0, false))

	assert_eq(label.get_theme_color(&"font_color"), Color8(0xff, 0xff, 0xff))
	assert_eq(label.get_theme_font_size(&"font_size"), 28)


func test_a_crit_is_yellow_and_56_pixels_high() -> void:
	var label := _label_of(_number_for(10.0, true))

	assert_eq(label.get_theme_color(&"font_color"), Color8(0xff, 0xe6, 0x00))
	assert_eq(label.get_theme_font_size(&"font_size"), 56)


func test_the_text_has_a_black_outline_for_every_background() -> void:
	var label := _label_of(_number_for(5.0, false))

	assert_eq(label.get_theme_color(&"font_outline_color"), Color8(0x00, 0x00, 0x00))
	assert_eq(label.get_theme_constant(&"outline_size"), 6)


func test_the_outline_comes_from_the_config() -> void:
	var custom := DamageNumberConfig.new()
	custom.outline_color = Color.RED
	custom.outline_size_px = 3
	var number := DamageNumberScene.instantiate() as DamageNumber
	number.config = custom
	number.show_hit(HIT_POSITION, DamageRoll.create(5.0, false))
	add_child_autofree(number)

	assert_eq(_label_of(number).get_theme_color(&"font_outline_color"), Color.RED)
	assert_eq(_label_of(number).get_theme_constant(&"outline_size"), 3)


func test_the_number_starts_above_the_hit() -> void:
	var number := _number_for(5.0, false)

	assert_eq(number.position, Vector2(500.0, 370.0))


func test_the_text_is_centered_on_the_position() -> void:
	var label := _label_of(_number_for(5.0, false))

	assert_almost_eq(label.position.x, -label.size.x / 2.0, 0.001)
	assert_almost_eq(label.position.y, -label.size.y / 2.0, 0.001)
	assert_gt(label.size.x, 0.0)


func test_the_style_comes_from_the_config() -> void:
	var custom := DamageNumberConfig.new()
	custom.normal_color = Color.GREEN
	custom.normal_font_size_px = 40
	var number := DamageNumberScene.instantiate() as DamageNumber
	number.config = custom
	number.show_hit(HIT_POSITION, DamageRoll.create(5.0, false))
	add_child_autofree(number)

	assert_eq(_label_of(number).get_theme_color(&"font_color"), Color.GREEN)
	assert_eq(_label_of(number).get_theme_font_size(&"font_size"), 40)


# Bewegung und Ausblenden


func test_it_rises_linearly_over_its_duration() -> void:
	var number := _number_for(5.0, false)

	number.advance(375.0)
	assert_almost_eq(number.position.y, 370.0 - 22.0, 0.001, "halbe Dauer, halber Aufstieg")

	number.advance(375.0 - 1.0)
	assert_almost_eq(number.position.y, 370.0 - 44.0 * (749.0 / 750.0), 0.001)


func test_it_advances_with_the_frames_of_the_engine() -> void:
	# `_process` ruft `advance` mit dem Delta in Millisekunden: Nach einer Viertelsekunde (von
	# 750 ms) ist die Zahl gestiegen, aber noch da.
	var number := _number_for(5.0, false)

	await wait_seconds(0.25)

	assert_lt(number.position.y, 370.0 - 5.0, "mehr als 5 Einheiten gestiegen")
	assert_false(number.is_queued_for_deletion())


func test_the_x_position_stays() -> void:
	var number := _number_for(5.0, false)

	number.advance(300.0)

	assert_eq(number.position.x, 500.0)


func test_it_is_fully_visible_until_the_fade_starts_then_fades() -> void:
	# Normal: Dauer 750 ms, Ausblenden ab 0,3 (225 ms), die letzten 525 ms.
	var number := _number_for(5.0, false)
	assert_eq(number.modulate.a, 1.0)

	number.advance(225.0)
	assert_eq(number.modulate.a, 1.0)

	number.advance(262.5)
	assert_almost_eq(number.modulate.a, 0.5, 0.001)


func test_a_number_removes_itself_when_its_duration_is_over() -> void:
	var number := _number_for(5.0, false)

	number.advance(749.0)
	assert_false(number.is_queued_for_deletion())
	number.advance(1.0)
	assert_true(number.is_queued_for_deletion())


func test_a_crit_stays_visible_longer_than_a_normal_hit() -> void:
	var normal := _number_for(5.0, false)
	var crit := _number_for(10.0, true)

	normal.advance(750.0)
	crit.advance(750.0)

	assert_true(normal.is_queued_for_deletion())
	assert_false(crit.is_queued_for_deletion())
	crit.advance(250.0)
	assert_true(crit.is_queued_for_deletion())


func test_a_crit_rises_the_same_distance_over_its_longer_duration() -> void:
	var crit := _number_for(10.0, true)

	crit.advance(500.0)

	# Halbe Dauer von 1000 ms: halber Aufstieg.
	assert_almost_eq(crit.position.y, 370.0 - 22.0, 0.001)
