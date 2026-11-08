extends GutTest

# Zu `radius` in warlock.behavior.ts (TheIdle) gibt es in der Referenz keinen Test; alle Tests sind
# neu, die Erwartung von Hand aus den Werten der Referenz gerechnet: Boss-Radius 11 * 5 = 55. Dazu
# eine Abweichung der Referenz: Der Versatz der Boss-Hitbox wirkt hier (NOTES.md).


func test_the_boss_hitbox_is_the_radius_times_the_scale_around_the_position() -> void:
	var visual := WarlockFixture.build_visual_config()

	var hitbox := WarlockShapes.get_boss_hitbox(Vector2(900.0, 500.0), visual)

	assert_eq(hitbox.center, Vector2(900.0, 500.0))
	assert_eq(hitbox.radius, 55.0)


func test_the_boss_radius_is_the_radius_times_the_scale() -> void:
	assert_eq(WarlockShapes.get_boss_radius(WarlockFixture.build_visual_config()), 55.0)


func test_the_boss_radius_follows_radius_and_scale_of_the_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_radius_px = 20.0
	visual.scale = 2.0

	assert_eq(WarlockShapes.get_boss_radius(visual), 40.0)
	assert_eq(WarlockShapes.get_boss_hitbox(Vector2.ZERO, visual).radius, 40.0)


func test_the_boss_hitbox_offset_is_scaled_and_added() -> void:
	# Versatz (2, -3) mal Skalierung 5 = (10, -15).
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_offset_px = Vector2(2.0, -3.0)

	var hitbox := WarlockShapes.get_boss_hitbox(Vector2(900.0, 500.0), visual)

	assert_eq(hitbox.center, Vector2(910.0, 485.0))
