extends GutTest

# Portiert aus `createWarlockWaveSprite` und `updateWarlockWaveSprite` (warlock.visuals.ts,
# TheIdle), ohne TS-Test (die Referenz hat keinen). Eine Welle des Warlock in der Szene: Der
# Inhaltsausschnitt von Bild 2 des Effekt-Sheets (x 48, y 8, 3 x 50 Pixel) wird um seine Mitte auf
# Dicke mal Länge gestreckt (`Dicke / 3`, `Länge / 50`), um den Flugwinkel (plus Versatz der Config)
# gedreht und auf die Mitte der Welle gesetzt. Optional (Config) tönt eine Farbe die Linie und ein
# zweites, additives Bild (Alpha 0,5, 1,8-fach breit) macht sie auf dunklem Grund sichtbarer. Wo die
# Welle ist und wie lang, entscheidet die Domain (`WarlockWave`); die Ansicht bekommt Ort, Winkel,
# Länge und Dicke.

const WarlockWaveViewScene = preload("res://src/features/boss_arena/warlock_wave_view.tscn")


func _view(visual: WarlockVisualConfig = null) -> WarlockWaveView:
	var view := WarlockWaveViewScene.instantiate() as WarlockWaveView
	view.setup(visual if visual != null else WarlockFixture.build_visual_config())
	return add_child_autofree(view) as WarlockWaveView


func _line_of(view: WarlockWaveView) -> Sprite2D:
	return view.get_node("%Line") as Sprite2D


func _glow_of(view: WarlockWaveView) -> Sprite2D:
	return view.get_node("%Glow") as Sprite2D


# --- Bild ---


func test_the_picture_is_the_content_rectangle_of_frame_two() -> void:
	# Bild 2 beginnt bei x = 100; der Ausschnitt (48, 8, 3, 50) liegt bei (148, 8).
	var texture := _line_of(_view()).texture as AtlasTexture

	assert_not_null(texture)
	assert_eq(texture.region, Rect2(148.0, 8.0, 3.0, 50.0))


func test_the_picture_comes_from_the_wave_sheet() -> void:
	var visual := WarlockFixture.build_visual_config()
	var texture := _line_of(_view(visual)).texture as AtlasTexture

	assert_same(texture.atlas, visual.wave_sheet)


func test_the_frame_number_and_rectangle_come_from_the_config() -> void:
	# Bild 4 beginnt bei x = 300; Ausschnitt (10, 20, 5, 30) liegt bei (310, 20).
	var visual := WarlockFixture.build_visual_config()
	visual.wave_frame = 4
	visual.wave_source_rect = Rect2i(10, 20, 5, 30)

	var texture := _line_of(_view(visual)).texture as AtlasTexture

	assert_eq(texture.region, Rect2(310.0, 20.0, 5.0, 30.0))


func test_the_line_is_centered_on_the_position_of_the_wave() -> void:
	assert_true(_line_of(_view()).centered)


# --- Ort, Winkel, Größe ---


func test_the_wave_sits_where_the_domain_says_and_turns_with_its_angle() -> void:
	var view := _view()

	view.show_wave(Vector2(300.0, 400.0), 0.5, 120.0, 9.0)

	assert_eq(view.position, Vector2(300.0, 400.0))
	assert_almost_eq(view.rotation, 0.5, 0.000001)


func test_the_rotation_offset_of_the_config_is_added_in_degrees() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.wave_rotation_offset_deg = 90.0
	var view := _view(visual)

	view.show_wave(Vector2.ZERO, 0.5, 120.0, 9.0)

	assert_almost_eq(view.rotation, 0.5 + PI / 2.0, 0.000001)


func test_thickness_and_length_stretch_the_content_rectangle() -> void:
	# Dicke 9 auf Breite 3 = Faktor 3; Länge 120 auf Höhe 50 = Faktor 2,4.
	var view := _view()

	view.show_wave(Vector2.ZERO, 0.0, 120.0, 9.0)

	var line := _line_of(view)
	assert_almost_eq(line.scale.x, 3.0, 0.0001)
	assert_almost_eq(line.scale.y, 2.4, 0.0001)


func test_the_size_follows_the_growing_length() -> void:
	var view := _view()
	view.show_wave(Vector2.ZERO, 0.0, 60.0, 9.0)
	assert_almost_eq(_line_of(view).scale.y, 1.2, 0.0001)

	view.show_wave(Vector2.ZERO, 0.0, 600.0, 9.0)

	assert_almost_eq(_line_of(view).scale.y, 12.0, 0.0001)


func test_the_factors_follow_the_size_of_the_source_rectangle() -> void:
	# Ausschnitt 6 breit, 25 hoch: Dicke 9 gibt 1,5, Länge 100 gibt 4.
	var visual := WarlockFixture.build_visual_config()
	visual.wave_source_rect = Rect2i(48, 8, 6, 25)
	var view := _view(visual)

	view.show_wave(Vector2.ZERO, 0.0, 100.0, 9.0)

	assert_almost_eq(_line_of(view).scale.x, 1.5, 0.0001)
	assert_almost_eq(_line_of(view).scale.y, 4.0, 0.0001)


# --- Tönung ---


func test_the_line_has_the_original_color_by_default() -> void:
	assert_eq(_line_of(_view()).modulate, Color.WHITE)


func test_a_tint_of_the_config_colors_the_line() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.wave_tint = Color(1.0, 0.5, 0.25)

	assert_eq(_line_of(_view(visual)).modulate, Color(1.0, 0.5, 0.25))


# --- Glow ---


func test_the_glow_is_off_by_default() -> void:
	assert_false(_glow_of(_view()).visible)


func test_the_glow_is_additive_with_the_alpha_of_the_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.wave_glow = true
	visual.wave_glow_alpha = 0.4
	var glow := _glow_of(_view(visual))

	assert_true(glow.visible)
	assert_almost_eq(glow.modulate.a, 0.4, 0.0001)
	var material := glow.material as CanvasItemMaterial
	assert_not_null(material)
	assert_eq(material.blend_mode, CanvasItemMaterial.BLEND_MODE_ADD)


func test_the_glow_is_wider_than_the_line_by_the_factor_of_the_config() -> void:
	# Dicke 9 gibt Breitenfaktor 3, mal 1,8 = 5,4; die Länge ist dieselbe.
	var visual := WarlockFixture.build_visual_config()
	visual.wave_glow = true
	var view := _view(visual)

	view.show_wave(Vector2.ZERO, 0.0, 120.0, 9.0)

	var glow := _glow_of(view)
	assert_almost_eq(glow.scale.x, 5.4, 0.0001)
	assert_almost_eq(glow.scale.y, 2.4, 0.0001)


func test_the_glow_uses_the_same_picture_as_the_line() -> void:
	var view := _view()

	assert_same(_glow_of(view).texture, _line_of(view).texture)


func test_the_glow_factor_comes_from_the_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.wave_glow = true
	visual.wave_glow_width_factor = 2.0
	var view := _view(visual)

	view.show_wave(Vector2.ZERO, 0.0, 120.0, 9.0)

	assert_almost_eq(_glow_of(view).scale.x, 6.0, 0.0001)
