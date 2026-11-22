extends GutTest

# Neu: die Meteore als Bild (`syncVisuals` in MeteorShowerController.ts): Warnung als Ring in
# 0xffaa00 mit Deckkraft 0,7, Einschlag gefüllt in 0xff2200 mit 0,55. Dazu die Optik aus
# Godot-Effekten (PRD Fähigkeiten-Wandlung 6): Fortschritt der Warnung, fallender Meteor mit
# Schweif, Einschlag mit Blitz, Brandfleck und Wackeln.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/meteor_shower_view.tscn")


func test_warning_and_strike_get_the_colors_of_the_config() -> void:
	var view := SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	var warning := HazardZone.create_warning(1, Vector2.ZERO, 120.0, 1500.0, 200.0)
	var strike := HazardZone.create(
		2, Vector2.ZERO, 120.0, HazardZone.State.ACTIVE, 200.0, 200.0, false
	)

	view.show_zones([warning, strike] as Array[HazardZone])

	assert_eq(view.get_zone_count(), 2)
	assert_eq(view.get_zone_color(warning), Color(Color8(0xff, 0xaa, 0x00), 0.7))
	assert_eq(view.get_zone_color(strike), Color(Color8(0xff, 0x22, 0x00), 0.55))


func test_an_empty_list_clears_the_meteors() -> void:
	var view := SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	view.show_zones(
		[HazardZone.create_warning(1, Vector2.ZERO, 120.0, 1500.0, 200.0)] as Array[HazardZone]
	)

	view.show_zones([] as Array[HazardZone])

	assert_eq(view.get_zone_count(), 0)


func _view() -> MeteorShowerView:
	var view := SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	return view


func _warning(remaining_ms: float) -> HazardZone:
	return HazardZone.create(
		7, Vector2(300, 200), 120.0, HazardZone.State.WARNING, remaining_ms, 200.0, false
	)


func _strike() -> HazardZone:
	return HazardZone.create(
		7, Vector2(300, 200), 120.0, HazardZone.State.ACTIVE, 200.0, 200.0, false
	)


func test_the_warning_progress_counts_from_the_first_sight_to_the_impact() -> void:
	var view := _view()
	view.show_zones([_warning(1500.0)] as Array[HazardZone])

	assert_eq(view.get_warning_progress(_warning(1500.0)), 0.0)
	view.show_zones([_warning(375.0)] as Array[HazardZone])
	assert_almost_eq(view.get_warning_progress(_warning(375.0)), 0.75, 0.0001)
	assert_eq(view.get_warning_progress(_strike()), 1.0)


func test_the_meteor_falls_only_in_the_last_part_of_the_warning_and_draws_a_trail() -> void:
	var view := _view()
	var fraction := view.config.visuals.fall_visible_fraction
	view.show_zones([_warning(1500.0)] as Array[HazardZone])
	assert_eq(view.get_falling_count(), 0)
	assert_eq(view.get_trail_count(), 0)

	view.show_zones([_warning(1500.0 * fraction * 0.5)] as Array[HazardZone])

	assert_eq(view.get_falling_count(), 1)
	assert_eq(view.get_trail_count(), 1)


func test_the_fall_starts_at_the_offset_speeds_up_and_ends_on_the_impact() -> void:
	var impact := Vector2(100, 50)
	var offset := Vector2(-200, -600)

	assert_eq(MeteorShowerView.get_fall_position(impact, offset, 0.2, 0.5), impact + offset)
	assert_eq(MeteorShowerView.get_fall_position(impact, offset, 0.5, 0.5), impact + offset)
	assert_eq(MeteorShowerView.get_fall_position(impact, offset, 1.0, 0.5), impact)
	var halfway := MeteorShowerView.get_fall_position(impact, offset, 0.75, 0.5)
	# Bei der halben Fallzeit ist erst ein Viertel der Strecke geschafft (er wird schneller).
	assert_eq(halfway, impact + offset * 0.75)


func test_an_impact_flashes_leaves_a_scorch_and_shakes_once() -> void:
	var view := _view()
	watch_signals(view)
	view.show_zones([_warning(100.0)] as Array[HazardZone])

	view.show_zones([_strike()] as Array[HazardZone])
	view.show_zones([_strike()] as Array[HazardZone])

	assert_eq(view.get_impact_count(), 1)
	assert_eq(view.get_scorch_count(), 1)
	assert_eq(view.get_trail_count(), 0, "der Schweif hört beim Einschlag auf")
	assert_signal_emit_count(view, "shake_requested", 1)


func test_flash_and_scorch_fade_away_after_their_time() -> void:
	var view := _view()
	var visuals := view.config.visuals
	view.show_zones([_strike()] as Array[HazardZone])

	view.advance_effects(maxf(visuals.flash_duration_s, visuals.shockwave_duration_s) + 0.01)
	assert_eq(view.get_impact_count(), 0)
	assert_eq(view.get_scorch_count(), 1)

	view.advance_effects(visuals.scorch_duration_s)
	assert_eq(view.get_scorch_count(), 0)


func test_the_real_config_has_valid_visuals() -> void:
	var view := _view()

	assert_eq(view.config.visuals.validate(), [] as Array[String])


func test_lava_fields_are_shown_and_cleared() -> void:
	var view := _view()
	var field := EmberPuddleField.new()
	field.spawn_sized(Vector2(100, 100), 80.0, 50.0, FirePuddleParams.new())

	view.show_lava(field.get_puddles())
	assert_eq(view.get_lava_count(), 1)
	view.show_lava([] as Array[EmberPuddle])
	assert_eq(view.get_lava_count(), 0)
