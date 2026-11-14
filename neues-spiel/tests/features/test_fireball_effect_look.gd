extends FireballWeaponTestCase

# Neu (Wunsch von Daniel, 14.11.2026): Der Feuerball aus Godot-Effekten statt aus dem Sprite. Mit
# `use_effect_look` zeigt das Geschoss einen `FireballEffectView` (Kern, Glühen, Funkenspur) und
# das Sprite ist verborgen; Größe und Helligkeit kommen vom Feuerball der Domain, ein Sonnenfeuer
# hat den Strahlenkranz. Der Einschlag ist ein Lichtblitz mit Funkenstoß und räumt sich nach
# `impact_lifetime_s` (0,4 s) auf. Das Sprite bleibt mit dem Schalter aus wie bisher.

const ProjectileScene = preload("res://src/features/boss_arena/fireball_projectile.tscn")


func _effect_view_of(projectile: FireballProjectile) -> FireballEffectView:
	return projectile.get_node_or_null("EffectView") as FireballEffectView


func _projectile_for(flight: FireballFlight) -> FireballProjectile:
	var projectile := ProjectileScene.instantiate() as FireballProjectile
	projectile.setup(flight, null, weapon.sprite_config, 22.5)
	return add_child_autofree(projectile) as FireballProjectile


func _flight() -> FireballFlight:
	return FlightFixture.flight_at(Vector2.ZERO)


func test_the_real_config_shows_the_effect_look_and_hides_the_sprite() -> void:
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	var projectile := weapon.get_projectiles()[0]
	var view := _effect_view_of(projectile)
	assert_not_null(view)
	assert_false(sprite_of(projectile).visible)
	assert_not_null(view.get_trail())
	assert_false(view.get_trail().local_coords, "die Spur bleibt in der Welt zurück")
	assert_false(view.is_sunfire())


func test_a_sunfire_is_bigger_and_has_no_corona_in_the_real_config() -> void:
	# Daniel (15.11.2026): Der Strahlenkranz war zu viel, er ist in der Config aus.
	assert_eq(weapon.sprite_config.effect_look.sunfire_ray_count, 0)
	var sunfire := _flight()
	sunfire.talents = FireballTalents.new()
	sunfire.talents.set_sunfire(2.5)
	sunfire.visual_scale = 2.5

	var view := _effect_view_of(_projectile_for(sunfire))
	var normal_view := _effect_view_of(_projectile_for(_flight()))

	assert_true(view.is_sunfire())
	assert_almost_eq(
		view.get_trail().scale_amount_max, normal_view.get_trail().scale_amount_max * 2.5, 0.001
	)


func test_without_the_switch_the_sprite_stays_as_before() -> void:
	use_sprite_look()

	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	var projectile := weapon.get_projectiles()[0]
	assert_null(_effect_view_of(projectile))
	assert_true(sprite_of(projectile).visible)


func test_the_effect_impact_bursts_and_removes_itself_after_its_lifetime() -> void:
	weapon.launch(Vector2(1750.0, 500.0), 0.0, stats())
	advance_until_resolved(far_target())
	var impact := weapon.get_impacts()[0]

	assert_false((impact.get_node("%Sprite") as AnimatedSprite2D).visible)
	assert_eq(impact.find_children("*", "CPUParticles2D", false, false).size(), 1)
	impact._process(0.2)
	assert_false(impact.is_queued_for_deletion())
	impact._process(0.25)
	assert_true(impact.is_queued_for_deletion())
	assert_eq(weapon.get_impacts().size(), 0)


func test_the_look_config_checks_its_values() -> void:
	var look := FireballEffectLookConfig.new()
	assert_eq(look.validate(), [] as Array[String])

	look.trail_size_max = 1.0
	look.glow_layers = 0
	var problems := look.validate()

	assert_true(problems.has("trail_size_max darf nicht unter trail_size_min liegen."))
	assert_true(problems.has("glow_layers muss mindestens 1 sein (ist 0)."))
	var sprite_config := FireballSpriteConfig.new()
	sprite_config.use_effect_look = true
	assert_true(sprite_config.validate().has("effect_look fehlt (nötig mit use_effect_look)."))
