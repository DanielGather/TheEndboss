extends FireballWeaponTestCase

# Neu, ohne TS-Vorlage: `spawnImpact`, `update` und `drawDebugHitboxes` (wizardFireball.visuals.ts
# und fireball.behavior.ts in TheIdle) als Szene: der Einschlag am Treffer und am Bahnende (ein
# eigenes Objekt, einmal abgespielt, kreisrund, nie gedreht), der Fehlschuss, die Obergrenze
# gleichzeitiger Einschläge und der Trefferkreis des Debug-Overlays. Abschuss, Flug und Treffer:
# test_fireball_weapon.gd. Erwartet wird von Hand gerechnet: Arena 1800 x 1013, Rand 30, Treffer bei
# Abstand <= 22,5 + Radius des Ziels.

# Einschlag am Treffer


func test_a_hit_shows_an_impact_at_the_hit_position() -> void:
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	advance_until_resolved(target_at(Vector2(500.0, 400.0), 10.0))

	assert_eq(weapon.get_impacts().size(), 1)
	assert_almost_eq(weapon.get_impacts()[0].position.x, 468.0, 0.01)
	assert_almost_eq(weapon.get_impacts()[0].position.y, 400.0, 0.01)


func test_an_impact_plays_the_impact_clip_scaled_with_the_pivot_and_not_rotated() -> void:
	use_sprite_look()
	weapon.launch(Vector2(300.0, 400.0), 0.7, stats())
	advance_until_resolved(target_at(Vector2(500.0, 600.0), 30.0))

	var impact := weapon.get_impacts()[0]
	var sprite := impact.get_node("%Sprite") as AnimatedSprite2D
	assert_eq(sprite.animation, &"impact")
	assert_eq(sprite.scale, Vector2(3.0, 3.0))
	assert_eq(sprite.offset, Vector2(-55.0, -51.0))
	assert_eq(impact.rotation, 0.0)
	assert_eq(sprite.sprite_frames.get_frame_count(&"impact"), 3)
	assert_false(sprite.sprite_frames.get_animation_loop(&"impact"))


func test_an_impact_removes_itself_when_its_animation_has_finished() -> void:
	use_sprite_look()
	weapon.launch(Vector2(1750.0, 500.0), 0.0, stats())
	advance_until_resolved(far_target())
	var impact := weapon.get_impacts()[0]

	(impact.get_node("%Sprite") as AnimatedSprite2D).animation_finished.emit()

	assert_eq(weapon.get_impacts().size(), 0)
	assert_true(impact.is_queued_for_deletion())


func test_at_the_limit_the_oldest_impact_is_removed() -> void:
	var limited_config := weapon.sprite_config.duplicate() as FireballSpriteConfig
	limited_config.impact_max_concurrent = 2
	weapon.sprite_config = limited_config

	for row in 2:
		weapon.launch(Vector2(1750.0, 100.0 + row * 100.0), 0.0, stats())
	advance_until_resolved(far_target())
	var first_two := weapon.get_impacts()
	assert_eq(first_two.size(), 2)

	weapon.launch(Vector2(1750.0, 300.0), 0.0, stats())
	advance_until_resolved(far_target())

	# Der erste Einschlag (y = 100) ist weg und freigegeben, übrig sind die bei y = 200 und 300.
	var impacts := weapon.get_impacts()
	assert_eq(impacts.size(), 2)
	assert_eq(impacts[0].position.y, 200.0)
	assert_eq(impacts[1].position.y, 300.0)
	assert_true(first_two[0].is_queued_for_deletion())
	assert_false(first_two[1].is_queued_for_deletion())


# Fehlschuss


func test_a_fireball_leaving_the_arena_is_reported_as_missed_and_impacts_at_the_edge() -> void:
	# Von (1750, 500) nach rechts: jenseits von x = 1830 verfehlt, der Einschlag liegt am Rand
	# (1800, 500), nicht außerhalb.
	watch_signals(weapon)
	weapon.launch(Vector2(1750.0, 500.0), 0.0, stats())

	advance_until_resolved(far_target())

	assert_signal_emit_count(weapon, "fireball_missed", 1)
	assert_signal_not_emitted(weapon, "hit_registered")
	assert_eq(weapon.get_projectiles().size(), 0)
	assert_eq(weapon.get_impacts().size(), 1)
	assert_eq(weapon.get_impacts()[0].position, Vector2(1800.0, 500.0))
	var reported_position := get_signal_parameters(weapon, "fireball_missed", 0)[0] as Vector2
	assert_eq(reported_position, Vector2(1800.0, 500.0))


func test_a_fireball_inside_the_arena_that_misses_the_target_keeps_flying() -> void:
	weapon.launch(Vector2(300.0, 100.0), 0.0, stats())

	weapon.advance(100.0, ARENA, far_target())

	assert_eq(weapon.get_projectiles().size(), 1)
	assert_eq(weapon.get_impacts().size(), 0)


# Debug-Kreise (Action `debug_toggle`, nur im Debug-Build)


func test_the_hit_circles_are_hidden_by_default_and_can_be_shown() -> void:
	weapon.launch(Vector2.ZERO, 0.0, stats())
	var projectile := weapon.get_projectiles()[0]
	assert_false(projectile.is_debug_visible())

	weapon.set_debug_visible(true)
	assert_true(projectile.is_debug_visible())
	assert_true(weapon.is_debug_visible())

	weapon.set_debug_visible(false)
	assert_false(projectile.is_debug_visible())


func test_a_fireball_launched_while_debug_is_on_shows_its_circle() -> void:
	weapon.set_debug_visible(true)

	weapon.launch(Vector2.ZERO, 0.0, stats())

	assert_true(weapon.get_projectiles()[0].is_debug_visible())
