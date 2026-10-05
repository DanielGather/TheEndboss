extends GutTest

# Portiert aus `createWarlockProjectileSprite` und `getWarlockProjectileRotation`
# (warlock.visuals.ts, TheIdle), ohne TS-Test (die Referenz hat keinen). Ein Geschoss des Warlock in
# der Szene: eine senkrechte Nadel (Warlock_Death.png, Bild 9), mit dem Drehpunkt (49,5; 48) an der
# Position, um den Flugwinkel plus 90° gedreht (sie steht im Bild senkrecht), dreifach vergrößert.
# Wo das Geschoss ist und was es trifft, entscheidet die Domain (`WarlockBolt`); die Ansicht folgt
# ihr.

const WarlockBoltViewScene = preload("res://src/features/boss_arena/warlock_bolt_view.tscn")


func _visual() -> WarlockVisualConfig:
	return WarlockFixture.build_visual_config()


func _effect_frames(visual: WarlockVisualConfig) -> SpriteFrames:
	return SpriteFramesBuilder.build(visual.get_effect_clips(), visual.frame_size)


func _view(bolt: WarlockBolt, visual: WarlockVisualConfig = null) -> WarlockBoltView:
	var config := visual if visual != null else _visual()
	var view := WarlockBoltViewScene.instantiate() as WarlockBoltView
	view.setup(bolt, _effect_frames(config), config)
	return add_child_autofree(view) as WarlockBoltView


func _sprite_of(view: WarlockBoltView) -> AnimatedSprite2D:
	return view.get_node("%Sprite") as AnimatedSprite2D


func test_the_view_sits_on_the_bolt() -> void:
	var view := _view(WarlockBolt.create(4, Vector2(300.0, 400.0), Vector2(100.0, 0.0)))

	assert_eq(view.position, Vector2(300.0, 400.0))
	assert_eq(view.get_bolt_id(), 4)


func test_the_picture_hangs_on_the_pivot_with_the_scale_of_the_config() -> void:
	# Drehpunkt (49,5; 48), Skalierung 3.
	var sprite := _sprite_of(_view(WarlockBolt.create(1, Vector2.ZERO, Vector2(100.0, 0.0))))

	assert_eq(sprite.offset, Vector2(-49.5, -48.0))
	assert_eq(sprite.scale, Vector2(3.0, 3.0))
	assert_false(sprite.centered)


func test_the_picture_is_the_projectile_frame() -> void:
	var sprite := _sprite_of(_view(WarlockBolt.create(1, Vector2.ZERO, Vector2(100.0, 0.0))))

	assert_eq(sprite.animation, &"projectile")
	assert_eq(sprite.sprite_frames.get_frame_count(&"projectile"), 1)


func test_a_bolt_flying_right_is_turned_by_the_offset() -> void:
	# Flugwinkel 0 plus 90° = PI / 2.
	var view := _view(WarlockBolt.create(1, Vector2.ZERO, Vector2(100.0, 0.0)))

	assert_almost_eq(view.rotation, PI / 2.0, 0.000001)


func test_a_bolt_flying_down_is_turned_to_pi() -> void:
	# Flugwinkel PI / 2 plus 90° = PI.
	var view := _view(WarlockBolt.create(1, Vector2.ZERO, Vector2(0.0, 100.0)))

	assert_almost_eq(view.rotation, PI, 0.000001)


func test_the_rotation_offset_comes_from_the_config() -> void:
	var visual := _visual()
	visual.projectile_rotation_offset_deg = 0.0

	var view := _view(WarlockBolt.create(1, Vector2.ZERO, Vector2(0.0, 100.0)), visual)

	assert_almost_eq(view.rotation, PI / 2.0, 0.000001)


func test_the_scale_comes_from_the_config() -> void:
	var visual := _visual()
	visual.projectile_scale = 6.0

	var view := _view(WarlockBolt.create(1, Vector2.ZERO, Vector2(100.0, 0.0)), visual)

	assert_eq(_sprite_of(view).scale, Vector2(6.0, 6.0))


func test_the_view_follows_the_bolt_when_it_flies() -> void:
	var bolt := WarlockBolt.create(1, Vector2(100.0, 100.0), Vector2(200.0, 0.0))
	var view := _view(bolt)

	bolt.advance(0.5)
	view.sync_to_bolt()

	assert_eq(view.position, Vector2(200.0, 100.0))


func test_the_rotation_stays_while_it_flies_straight() -> void:
	var bolt := WarlockBolt.create(1, Vector2.ZERO, Vector2(0.0, 100.0))
	var view := _view(bolt)

	bolt.advance(0.5)
	view.sync_to_bolt()

	assert_almost_eq(view.rotation, PI, 0.000001)
