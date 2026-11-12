extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 9.1): Die Arkankugel ohne
# Feuerball-Bild kann gestreckt sein (`body_stretch`, der Knochenspeer ist ein schmaler Splitter)
# und ihr Glühen eine eigene Farbe haben (`glow_tint`, türkis hinter dem knochenweißen Speer). Die
# Standardwerte (1 × 1, Weiß) lassen die Kugel des Warlock unverändert.

const OrbViewScene = preload("res://src/features/boss_arena/attacks/arcane_orb_view.tscn")


func _config() -> WarlockArcaneOrbConfig:
	var config := WarlockArcaneOrbConfig.new()
	config.sprite = load("res://src/config/fireball_sprite_config.tres") as FireballSpriteConfig
	config.use_fireball_sprite = false
	config.scale = 2.0
	config.hitbox_radius_px = 14.0
	return config


func _view_of(config: WarlockArcaneOrbConfig) -> ArcaneOrbView:
	var view := OrbViewScene.instantiate() as ArcaneOrbView
	view.setup(config, ArcaneOrbArt.build(config))
	add_child_autofree(view)
	return view


func test_by_default_the_disc_is_round_and_the_glow_white() -> void:
	var config := _config()
	var view := _view_of(config)

	var disc := view.get_node("%Disc") as Sprite2D
	var glow := view.get_node("%Glow") as Sprite2D
	assert_almost_eq(disc.scale.x, disc.scale.y, 0.0001)
	assert_eq(glow.modulate, Color(1.0, 1.0, 1.0, config.glow_alpha))


func test_the_body_stretch_stretches_the_disc_along_the_flight() -> void:
	var round_disc := _view_of(_config()).get_node("%Disc") as Sprite2D
	var config := _config()
	config.body_stretch = Vector2(2.4, 0.7)

	var disc := _view_of(config).get_node("%Disc") as Sprite2D

	assert_almost_eq(disc.scale.x, round_disc.scale.x * 2.4, 0.0001)
	assert_almost_eq(disc.scale.y, round_disc.scale.y * 0.7, 0.0001)


func test_the_glow_tint_colours_the_glow_with_its_alpha() -> void:
	var config := _config()
	config.glow_tint = Color("3fe0c5")
	config.glow_alpha = 0.5

	var glow := _view_of(config).get_node("%Glow") as Sprite2D

	assert_eq(glow.modulate, Color(Color("3fe0c5"), 0.5))


func test_a_stretch_that_is_not_positive_is_rejected() -> void:
	var config := _config()
	config.body_stretch = Vector2(0.0, 1.0)

	assert_string_contains(" ".join(config.validate()), "body_stretch")
