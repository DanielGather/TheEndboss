extends FireballWeaponTestCase

# Neu, ohne TS-Vorlage: `FireballAttack` und `WizardFireballVisuals` (fireball.behavior.ts und
# wizardFireball.visuals.ts in TheIdle) als Szene: Die Waffe führt aus, was die Domain entscheidet
# (`FireballAttack`, `FireballFlight`), und zeigt es: ein Geschoss je Feuerball (Flug-Clip, in
# Flugrichtung gedreht, nie gespiegelt). Sie meldet Treffer per Signal; was der Treffer anrichtet,
# entscheidet der Aufrufer (die Arena, Regel 10: Call down, signal up). Hier: Abschuss, Flug,
# Abklingzeit und Treffer. Einschläge, Fehlschüsse und Debug-Kreise:
# test_fireball_weapon_impacts.gd; die Domain-Tests stehen in tests/domain/combat/. Erwartet wird
# von Hand gerechnet: Geschwindigkeit 700, Treffer bei Abstand <= 22,5 + Radius des Ziels.

# Abschuss und Geschoss


func test_a_launch_adds_one_flying_fireball_at_the_origin() -> void:
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	assert_eq(weapon.get_projectiles().size(), 1)
	assert_eq(weapon.get_projectiles()[0].position, Vector2(300.0, 400.0))


func test_the_sprite_plays_the_flight_clip_scaled_with_the_pivot_on_the_position() -> void:
	# Skalierung 3, Drehpunkt (55, 51): Das Bild ist um den Flugkopf nach links oben verschoben.
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	var sprite := sprite_of(weapon.get_projectiles()[0])
	assert_eq(sprite.animation, &"flight")
	assert_true(sprite.is_playing())
	assert_eq(sprite.scale, Vector2(3.0, 3.0))
	assert_eq(sprite.offset, Vector2(-55.0, -51.0))
	assert_false(sprite.centered)
	assert_eq(sprite.sprite_frames.get_frame_count(&"flight"), 4)


func test_the_hit_circle_has_the_radius_of_the_config_not_the_size_of_the_sprite() -> void:
	# Trefferradius 22,5; der Sprite ist dreimal so groß wie das Bild, daran hängt er nicht.
	weapon.launch(Vector2.ZERO, 0.0, stats())

	assert_eq(weapon.get_projectiles()[0].get_hit_radius(), 22.5)


func test_the_fireball_is_rotated_into_the_flight_direction() -> void:
	weapon.launch(Vector2(300.0, 400.0), 0.5, stats())

	assert_almost_eq(weapon.get_projectiles()[0].rotation, 0.5, 0.0001)


func test_a_fireball_flying_left_is_rotated_but_never_mirrored() -> void:
	# Der Schweif zeigt immer nach hinten: gedreht um 180 Grad, die x-Skalierung bleibt positiv.
	weapon.launch(Vector2(300.0, 400.0), PI, stats())

	var projectile := weapon.get_projectiles()[0]
	assert_almost_eq(projectile.rotation, PI, 0.0001)
	assert_gt(sprite_of(projectile).scale.x, 0.0)


func test_the_rotation_offset_of_the_config_is_added() -> void:
	var rotated_config := weapon.sprite_config.duplicate() as FireballSpriteConfig
	rotated_config.flight_rotation_offset_deg = 90.0
	weapon.sprite_config = rotated_config

	weapon.launch(Vector2.ZERO, 0.0, stats())

	assert_almost_eq(weapon.get_projectiles()[0].rotation, PI / 2.0, 0.0001)


func test_the_damage_is_rolled_at_the_launch_from_the_stats() -> void:
	weapon.launch(Vector2.ZERO, 0.0, stats(7.5, 0.0))
	weapon.launch(Vector2.ZERO, 0.0, stats(7.5, 1.0))

	var plain := weapon.get_projectiles()[0].flight.damage_roll
	var crit := weapon.get_projectiles()[1].flight.damage_roll
	assert_eq(plain.damage, 7.5)
	assert_false(plain.is_crit)
	assert_eq(crit.damage, 15.0)
	assert_true(crit.is_crit)


# Abklingzeit


func test_launching_does_not_start_the_cooldown() -> void:
	weapon.launch(Vector2.ZERO, 0.0, stats())

	assert_true(weapon.can_throw())


func test_the_cooldown_starts_on_command_and_runs_with_the_frames() -> void:
	weapon.start_cooldown(0.0)
	assert_false(weapon.can_throw())

	weapon.advance(499.0, ARENA, far_target())
	assert_false(weapon.can_throw())
	weapon.advance(1.0, ARENA, far_target())
	assert_true(weapon.can_throw())


# Flug und Treffer


func test_a_frame_moves_the_fireball_by_velocity_times_time() -> void:
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	weapon.advance(100.0, ARENA, far_target())

	# 700 Einheiten pro Sekunde mal 0,1 s = 70 nach rechts.
	var projectile := weapon.get_projectiles()[0]
	assert_almost_eq(projectile.position.x, 370.0, 0.001)
	assert_almost_eq(projectile.position.y, 400.0, 0.001)


func test_a_hit_reports_position_and_damage_and_removes_the_fireball() -> void:
	# Ziel (500, 400) mit Radius 10: Berührung bei Abstand 32,5. Start (300, 400), 11,2 Einheiten
	# je Frame: Nach 15 Frames steht er bei x = 468 (Abstand 32 <= 32,5), davor bei 456,8.
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats(10.0, 0.0))
	var flying_projectile := weapon.get_projectiles()[0]

	advance_until_resolved(CircleHitbox.create(Vector2(500.0, 400.0), 10.0))

	assert_true(flying_projectile.is_queued_for_deletion())
	assert_signal_emit_count(weapon, "hit_registered", 1)
	var hit_arguments: Array = get_signal_parameters(weapon, "hit_registered", 0)
	assert_almost_eq((hit_arguments[0] as Vector2).x, 468.0, 0.01)
	assert_almost_eq((hit_arguments[0] as Vector2).y, 400.0, 0.01)
	assert_eq((hit_arguments[1] as DamageRoll).damage, 10.0)
	assert_signal_not_emitted(weapon, "fireball_missed")
	assert_eq(weapon.get_projectiles().size(), 0)


func test_the_hit_radius_comes_from_the_fireball_config() -> void:
	# Mit Radius 100 trifft er schon bei Abstand 110 (Ziel (500, 400), Radius 10): nach 9 Frames bei
	# x = 300 + 9 * 11,2 = 400,8; mit den 22,5 der echten Config erst bei 468.
	var wide_config := weapon.fireball_config.duplicate() as FireballConfig
	wide_config.hit_radius = 100.0
	weapon.fireball_config = wide_config
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	advance_until_resolved(CircleHitbox.create(Vector2(500.0, 400.0), 10.0))

	var hit_position := get_signal_parameters(weapon, "hit_registered", 0)[0] as Vector2
	assert_almost_eq(hit_position.x, 400.8, 0.01)


func test_the_exit_margin_comes_from_the_fireball_config() -> void:
	# Mit Rand 500 fliegt der Feuerball bei x = 1974 noch (die echten 30 hätte er bei 1830 verlassen).
	var wide_config := weapon.fireball_config.duplicate() as FireballConfig
	wide_config.arena_exit_margin = 500.0
	weapon.fireball_config = wide_config
	watch_signals(weapon)
	weapon.launch(Vector2(1750.0, 500.0), 0.0, stats())

	for step in 20:
		weapon.advance(FRAME_MS, ARENA, far_target())

	assert_signal_not_emitted(weapon, "fireball_missed")
	assert_eq(weapon.get_projectiles().size(), 1)


func test_a_fireball_hits_only_once() -> void:
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	for step in 40:
		weapon.advance(FRAME_MS, ARENA, CircleHitbox.create(Vector2(500.0, 400.0), 10.0))

	assert_signal_emit_count(weapon, "hit_registered", 1)


func test_a_crit_is_reported_as_a_crit() -> void:
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats(10.0, 1.0))

	advance_until_resolved(CircleHitbox.create(Vector2(500.0, 400.0), 10.0))

	var damage_roll := get_signal_parameters(weapon, "hit_registered", 0)[1] as DamageRoll
	assert_true(damage_roll.is_crit)
	assert_eq(damage_roll.damage, 20.0)
