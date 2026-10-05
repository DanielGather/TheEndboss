extends GutTest

# Portiert aus `createWarlockPillarSprite`, `updateWarlockPillarSprite` und
# `createWarlockPillarFadeOutSprite` (warlock.visuals.ts, TheIdle), ohne TS-Test (die Referenz hat
# keinen). Eine Feuersäule in der Szene: dreifach vergrößert, der Ring (Anker (49,5; 54,5)) auf der
# Ringmitte; in der Warnung ein stehendes Bild (Bild 3 des Effekt-Sheets), im Schaden eine Schleife
# (Bilder 4-7, 10 fps), beim Ausklingen einmal Bilder 8-9. Welcher Zustand gilt, entscheidet die
# Domain (`HazardZone`, `WarlockPillarFadeOut`); die Ansicht zeigt ihn. Das Sortieren nach y
# ("weiter unten = weiter vorn") übernimmt der Behälter (`y_sort_enabled` am Boss).

const WarlockPillarViewScene = preload("res://src/features/boss_arena/warlock_pillar_view.tscn")


func _view(visual: WarlockVisualConfig = null) -> WarlockPillarView:
	var config := visual if visual != null else WarlockFixture.build_visual_config()
	var view := WarlockPillarViewScene.instantiate() as WarlockPillarView
	view.setup(SpriteFramesBuilder.build(config.get_effect_clips(), config.frame_size), config)
	return add_child_autofree(view) as WarlockPillarView


func _sprite_of(view: WarlockPillarView) -> AnimatedSprite2D:
	return view.get_node("%Sprite") as AnimatedSprite2D


func _warning_zone(zone_id: int = 1, point: Vector2 = Vector2(300.0, 400.0)) -> HazardZone:
	return HazardZone.create_warning(zone_id, point, 50.0, 1000.0, 2500.0)


func _active_zone(zone_id: int = 1, point: Vector2 = Vector2(300.0, 400.0)) -> HazardZone:
	return HazardZone.create(zone_id, point, 50.0, HazardZone.State.ACTIVE, 2000.0, 2500.0, false)


# --- Aufbau ---


func test_the_picture_hangs_on_the_ring_center_with_the_scale_of_the_config() -> void:
	# Anker (49,5; 54,5), Skalierung 3.
	var sprite := _sprite_of(_view())

	assert_eq(sprite.offset, Vector2(-49.5, -54.5))
	assert_eq(sprite.scale, Vector2(3.0, 3.0))
	assert_false(sprite.centered)


func test_the_scale_and_anchor_come_from_the_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.pillar_scale = 2.0
	visual.pillar_anchor_px = Vector2(40.0, 50.0)

	var sprite := _sprite_of(_view(visual))

	assert_eq(sprite.scale, Vector2(2.0, 2.0))
	assert_eq(sprite.offset, Vector2(-40.0, -50.0))


func test_a_new_view_shows_neither_a_pillar_nor_a_fade_out() -> void:
	var view := _view()

	assert_eq(view.get_zone_id(), -1)
	assert_eq(view.get_fade_out_id(), -1)


# --- Warnung ---


func test_a_view_switched_back_to_the_warning_stands_still_again() -> void:
	var view := _view()
	view.show_zone(_active_zone())
	assert_true(_sprite_of(view).is_playing())

	view.show_zone(_warning_zone())

	assert_eq(_sprite_of(view).animation, &"pillar_warning")
	assert_false(_sprite_of(view).is_playing())


func test_a_warning_shows_the_still_warning_picture_on_the_zone() -> void:
	var view := _view()

	view.show_zone(_warning_zone(1, Vector2(300.0, 400.0)))

	var sprite := _sprite_of(view)
	assert_eq(view.position, Vector2(300.0, 400.0))
	assert_eq(sprite.animation, &"pillar_warning")
	assert_eq(sprite.frame, 0)
	assert_false(sprite.is_playing(), "die Warnung steht für die ganze Warndauer")


func test_the_view_knows_its_zone() -> void:
	var view := _view()

	view.show_zone(_warning_zone(7))

	assert_eq(view.get_zone_id(), 7)


# --- Schaden ---


func test_an_active_zone_plays_the_damage_loop() -> void:
	var view := _view()
	view.show_zone(_warning_zone())

	view.show_zone(_active_zone())

	var sprite := _sprite_of(view)
	assert_eq(sprite.animation, &"pillar_damage")
	assert_eq(sprite.frame, 0)
	assert_true(sprite.is_playing())
	assert_true(sprite.sprite_frames.get_animation_loop(&"pillar_damage"))
	assert_eq(sprite.sprite_frames.get_frame_count(&"pillar_damage"), 4)


func test_an_active_zone_that_is_shown_first_plays_the_loop_at_once() -> void:
	var view := _view()

	view.show_zone(_active_zone())

	assert_eq(_sprite_of(view).animation, &"pillar_damage")
	assert_true(_sprite_of(view).is_playing())


func test_the_same_state_shown_again_does_not_start_over() -> void:
	var view := _view()
	view.show_zone(_active_zone())
	_sprite_of(view).set_frame_and_progress(2, 0.0)

	view.show_zone(_active_zone())

	assert_eq(_sprite_of(view).frame, 2)


func test_a_warning_shown_again_stays_a_still_picture() -> void:
	var view := _view()
	view.show_zone(_warning_zone())

	view.show_zone(_warning_zone())

	assert_false(_sprite_of(view).is_playing())
	assert_eq(_sprite_of(view).frame, 0)


# --- Ausklingen ---


func test_a_fade_out_plays_once_on_the_place_of_the_pillar() -> void:
	var view := _view()

	view.show_fade_out(WarlockPillarFadeOut.create(3, Vector2(500.0, 600.0)))

	var sprite := _sprite_of(view)
	assert_eq(view.position, Vector2(500.0, 600.0))
	assert_eq(sprite.animation, &"pillar_fade_out")
	assert_true(sprite.is_playing())
	assert_false(sprite.sprite_frames.get_animation_loop(&"pillar_fade_out"))
	assert_eq(sprite.sprite_frames.get_frame_count(&"pillar_fade_out"), 2)


func test_a_fade_out_shown_again_does_not_start_over() -> void:
	var view := _view()
	var fade_out := WarlockPillarFadeOut.create(3, Vector2(500.0, 600.0))
	view.show_fade_out(fade_out)
	_sprite_of(view).set_frame_and_progress(1, 0.0)

	view.show_fade_out(fade_out)

	assert_eq(_sprite_of(view).frame, 1)


func test_the_view_knows_its_fade_out() -> void:
	var view := _view()

	view.show_fade_out(WarlockPillarFadeOut.create(9, Vector2.ZERO))

	assert_eq(view.get_fade_out_id(), 9)
