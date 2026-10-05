extends GutTest

# Portiert aus wizardFireball.config.ts (WIZARD_FIREBALL_CONFIG, TheIdle, game/attacks/fireball/),
# ohne TS-Test (die Referenz hat keinen): das Aussehen des Feuerballs (Flug und Einschlag aus
# `Wizard_Fireball.png`). Nur Optik; Geschwindigkeit, Abklingzeit und Trefferradius stehen in der
# `FireballConfig`, Schaden in den Charakterwerten. Bildnummern sind 1-basiert, Bilder 1 bis 4 sind
# der Flug, 5 bis 7 der Einschlag (docs/sprites.md).
#
# Nicht übernommen (siehe docs/migration/NOTES.md): `assetsPath` und `file` (die Datei ist die
# `Texture2D` der Clips), `hitbox.radiusPx` (der Trefferradius steht in der `FireballConfig`,
# getrennt vom Sprite) und die drei Werte, die nur die Upgrades des Dungeons lesen
# (`scaleToAoeRadius`, `largestFrameDiameterPx`, `playOnPierce`; Phase 8).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz und die echte Sheet-Datei.

const CONFIG_DIRECTORY: String = "res://src/config"
const FIREBALL_SPRITE_CONFIG_PATH: String = "res://src/config/fireball_sprite_config.tres"


func _build_sheet(frame_count: int) -> Texture2D:
	return ImageTexture.create_from_image(
		Image.create(frame_count * 100, 100, false, Image.FORMAT_RGBA8)
	)


func _build_valid_config() -> FireballSpriteConfig:
	var sheet := _build_sheet(7)
	var config := FireballSpriteConfig.new()
	config.flight = SpriteClipDef.new()
	config.flight.sheet = sheet
	config.flight.frames = [1, 2, 3, 4] as Array[int]
	config.impact = SpriteClipDef.new()
	config.impact.sheet = sheet
	config.impact.frames = [5, 6, 7] as Array[int]
	config.impact.loop = false
	return config


func _load_real_config() -> FireballSpriteConfig:
	var config := load(FIREBALL_SPRITE_CONFIG_PATH) as FireballSpriteConfig
	assert_not_null(
		config, "%s lässt sich nicht als FireballSpriteConfig laden" % FIREBALL_SPRITE_CONFIG_PATH
	)
	return config


func _problems_of(config: FireballSpriteConfig) -> String:
	return " ".join(config.validate())


func test_all_fireball_sprite_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, FireballSpriteConfig)

	assert_gt(all_configs.size(), 0, "Keine FireballSpriteConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as FireballSpriteConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_image_and_flight_values_of_the_reference() -> void:
	# frameSize 100, pivotPx (55, 51), flight { frames 1-4, fps 12, loop true, scale 3,
	# rotationOffsetDeg 0 }.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.frame_size, 100)
	assert_eq(config.pivot_px, Vector2(55.0, 51.0))
	assert_eq(config.flight.frames, [1, 2, 3, 4] as Array[int])
	assert_eq(config.flight.fps, 12.0)
	assert_true(config.flight.loop)
	assert_eq(config.flight_scale, 3.0)
	assert_eq(config.flight_rotation_offset_deg, 0.0)


func test_the_real_config_has_the_impact_and_debug_values_of_the_reference() -> void:
	# impact { frames 5-7, fps 14, scale 3, maxConcurrent 40 } (einmal, keine Schleife),
	# debug { hitboxColor 0xffa500 }, die Linienbreite 2 stand fest im Code.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.impact.frames, [5, 6, 7] as Array[int])
	assert_eq(config.impact.fps, 14.0)
	assert_false(config.impact.loop)
	assert_eq(config.impact_scale, 3.0)
	assert_eq(config.impact_max_concurrent, 40)
	assert_eq(config.debug_hitbox_color, Color8(0xff, 0xa5, 0x00))
	assert_eq(config.debug_line_width_px, 2.0)


func test_both_clips_use_the_real_fireball_sheet_with_seven_frames() -> void:
	# docs/sprites.md: Wizard_Fireball.png, 700 x 100, 7 Bilder (1-4 Flug, 5-7 Einschlag).
	var config := _load_real_config()
	if config == null:
		return

	for clip: SpriteClipDef in [config.flight, config.impact]:
		assert_eq(clip.sheet.resource_path, "res://assets/charakter/wizard/Wizard_Fireball.png")
		assert_eq(clip.sheet.get_width(), 700)
		assert_eq(clip.sheet.get_height(), 100)


func test_the_clips_have_the_names_flight_and_impact() -> void:
	var config := _build_valid_config()

	var clips := config.get_clips()

	assert_eq(clips.keys(), [&"flight", &"impact"])
	assert_same(clips[&"flight"], config.flight)
	assert_same(clips[&"impact"], config.impact)


func test_the_clips_build_sprite_frames_with_four_and_three_frames() -> void:
	var config := _load_real_config()
	if config == null:
		return

	var sprite_frames := SpriteFramesBuilder.build(config.get_clips(), config.frame_size)

	assert_eq(sprite_frames.get_frame_count(&"flight"), 4)
	assert_eq(sprite_frames.get_frame_count(&"impact"), 3)
	assert_true(sprite_frames.get_animation_loop(&"flight"))
	assert_false(sprite_frames.get_animation_loop(&"impact"))


func test_a_valid_config_has_no_problems() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_a_missing_clip_is_reported() -> void:
	var without_flight := _build_valid_config()
	without_flight.flight = null
	var without_impact := _build_valid_config()
	without_impact.impact = null

	assert_string_contains(_problems_of(without_flight), "flight fehlt")
	assert_string_contains(_problems_of(without_impact), "impact fehlt")


func test_a_broken_clip_is_reported_with_its_name() -> void:
	var config := _build_valid_config()
	config.impact.frames = [5, 6, 8] as Array[int]

	assert_string_contains(_problems_of(config), "impact:")


func test_a_frame_size_of_zero_or_below_is_rejected() -> void:
	var config := _build_valid_config()
	config.frame_size = 0

	assert_string_contains(_problems_of(config), "frame_size")


func test_a_pivot_outside_the_frame_or_not_finite_is_rejected() -> void:
	for invalid_pivot: Vector2 in [Vector2(-1.0, 50.0), Vector2(50.0, 101.0), Vector2(NAN, 50.0)]:
		var config := _build_valid_config()
		config.pivot_px = invalid_pivot

		assert_string_contains(_problems_of(config), "pivot_px", "%s" % invalid_pivot)


func test_a_pivot_exactly_on_the_edge_of_the_frame_is_valid() -> void:
	for edge_pivot: Vector2 in [
		Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(0.0, 100.0), Vector2(100.0, 100.0)
	]:
		var config := _build_valid_config()
		config.pivot_px = edge_pivot

		assert_eq(config.validate(), [] as Array[String], "%s" % edge_pivot)


func test_a_scale_of_zero_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_scale: float in [0.0, -3.0, NAN, INF]:
		var flight_config := _build_valid_config()
		flight_config.flight_scale = invalid_scale
		var impact_config := _build_valid_config()
		impact_config.impact_scale = invalid_scale

		assert_string_contains(_problems_of(flight_config), "flight_scale", "%s" % invalid_scale)
		assert_string_contains(_problems_of(impact_config), "impact_scale", "%s" % invalid_scale)


func test_a_rotation_offset_that_is_not_finite_is_rejected() -> void:
	for invalid_offset: float in [NAN, INF]:
		var config := _build_valid_config()
		config.flight_rotation_offset_deg = invalid_offset

		assert_string_contains(_problems_of(config), "flight_rotation_offset_deg")


func test_a_limit_of_impacts_below_one_is_rejected() -> void:
	var config := _build_valid_config()
	config.impact_max_concurrent = 0

	assert_string_contains(_problems_of(config), "impact_max_concurrent")


func test_a_debug_line_width_of_zero_or_below_is_rejected() -> void:
	for invalid_width: float in [0.0, -1.0, NAN]:
		var config := _build_valid_config()
		config.debug_line_width_px = invalid_width

		assert_string_contains(_problems_of(config), "debug_line_width_px", "%s" % invalid_width)
