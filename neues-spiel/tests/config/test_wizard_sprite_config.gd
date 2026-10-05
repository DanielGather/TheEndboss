extends GutTest

# Portiert aus wizard.config.ts (WIZARD_SPRITE_CONFIG, TheIdle, features/player/), ohne TS-Test
# (die Referenz hat keinen). Alle Werte der Referenz, jeder einzeln editierbar (Regel 8): Größe und
# Anker der Figur, Mündungspunkt, Hitbox, die vier Clips, Zauber, Tod, Debug-Farben. Nicht
# übernommen (siehe docs/migration/NOTES.md): `assetsPath` (die Datei ist die `Texture2D` des
# Clips), `hitbox.shape` ("circle", es gibt nur Kreise) und der Rückfall `hitbox.radiusPx = null`
# (der Radius ist immer gesetzt, 6). Dazu zwei Werte, die in WizardSprite.ts als Konstante
# standen (`DEBUG_MARKER_RADIUS_PX` 3 und die Linienbreite 2). Die Sheets sind die der Referenz
# (docs/sprites.md): Die Tests prüfen Größe und Bildzahl der echten Dateien.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config"
const WIZARD_SPRITE_CONFIG_PATH: String = "res://src/config/wizard_sprite_config.tres"
const SHEET_DIRECTORY: String = "res://assets/charakter/wizard/"


func _build_sheet(frame_count: int) -> Texture2D:
	return ImageTexture.create_from_image(
		Image.create(frame_count * 100, 100, false, Image.FORMAT_RGBA8)
	)


func _build_clip(frame_count: int, frame_numbers: Array[int]) -> SpriteClipDef:
	var clip := SpriteClipDef.new()
	clip.sheet = _build_sheet(frame_count)
	clip.frames = frame_numbers
	return clip


func _build_valid_config() -> WizardSpriteConfig:
	var config := WizardSpriteConfig.new()
	config.idle = _build_clip(6, [1, 2, 3, 4, 5, 6])
	config.walk = _build_clip(8, [1, 2, 3, 4, 5, 6, 7, 8])
	config.cast = _build_clip(9, [5, 6, 7, 8, 9])
	config.death = _build_clip(4, [1, 2, 3, 4])
	return config


func _load_real_config() -> WizardSpriteConfig:
	var config := load(WIZARD_SPRITE_CONFIG_PATH) as WizardSpriteConfig
	assert_not_null(
		config, "%s lässt sich nicht als WizardSpriteConfig laden" % WIZARD_SPRITE_CONFIG_PATH
	)
	return config


func test_all_wizard_sprite_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WizardSpriteConfig)

	assert_gt(all_configs.size(), 0, "Keine WizardSpriteConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as WizardSpriteConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_figure_values_of_the_reference() -> void:
	# frameSize 100, scale 3, anchorPx (50, 48), footOffsetPx 9, muzzleOffsetPx (24, 3),
	# facingDeadzonePx 4, walkThresholdPxPerSec 5.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.frame_size, 100)
	assert_eq(config.scale, 3.0)
	assert_eq(config.anchor_px, Vector2(50.0, 48.0))
	assert_eq(config.foot_offset_px, 9.0)
	assert_eq(config.muzzle_offset_px, Vector2(24.0, 3.0))
	assert_eq(config.facing_deadzone_px, 4.0)
	assert_eq(config.walk_threshold_px_per_s, 5.0)


func test_the_real_config_has_the_hitbox_cast_death_and_debug_values_of_the_reference() -> void:
	# hitbox { radiusPx 6, offsetXPx 0, offsetYPx 0 }, cast { releaseFrame 1,
	# syncProjectileToReleaseFrame false }, death { delayResultScreenMs 1200, freezeWorld false },
	# debug { showHitboxes false, hitboxColor 0x00ff66, anchorColor 0xffffff, muzzleColor 0xff4040 }.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.hitbox_radius_px, 6.0)
	assert_eq(config.hitbox_offset_px, Vector2.ZERO)
	assert_eq(config.cast_release_frame, 1)
	assert_false(config.cast_sync_projectile_to_release_frame)
	assert_eq(config.death_result_delay_ms, 1200)
	assert_false(config.death_freezes_world)
	assert_false(config.debug_show_hitboxes)
	assert_eq(config.debug_hitbox_color, Color8(0x00, 0xff, 0x66))
	assert_eq(config.debug_anchor_color, Color8(0xff, 0xff, 0xff))
	assert_eq(config.debug_muzzle_color, Color8(0xff, 0x40, 0x40))
	assert_eq(config.debug_marker_radius_px, 3.0)
	assert_eq(config.debug_line_width_px, 2.0)


func test_the_real_idle_and_walk_clips_have_the_values_of_the_reference() -> void:
	# idle: Wizard_Idle.png, Bilder 1-6, 6 fps, Schleife. walk: Wizard_Walk.png, Bilder 1-8, 10 fps,
	# Schleife.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.idle.sheet.resource_path, SHEET_DIRECTORY + "Wizard_Idle.png")
	assert_eq(config.idle.frames, [1, 2, 3, 4, 5, 6] as Array[int])
	assert_eq(config.idle.fps, 6.0)
	assert_true(config.idle.loop)
	assert_eq(config.walk.sheet.resource_path, SHEET_DIRECTORY + "Wizard_Walk.png")
	assert_eq(config.walk.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq(config.walk.fps, 10.0)
	assert_true(config.walk.loop)


func test_the_real_cast_and_death_clips_have_the_values_of_the_reference() -> void:
	# cast: Wizard_Cast.png, nur die Schussphase Bilder 5-9, 16 fps, einmal. death:
	# Wizard_Death.png, Bilder 1-4, 8 fps, einmal.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.cast.sheet.resource_path, SHEET_DIRECTORY + "Wizard_Cast.png")
	assert_eq(config.cast.frames, [5, 6, 7, 8, 9] as Array[int])
	assert_eq(config.cast.fps, 16.0)
	assert_false(config.cast.loop)
	assert_eq(config.death.sheet.resource_path, SHEET_DIRECTORY + "Wizard_Death.png")
	assert_eq(config.death.frames, [1, 2, 3, 4] as Array[int])
	assert_eq(config.death.fps, 8.0)
	assert_false(config.death.loop)


func test_the_real_sheets_are_the_files_of_the_inventory() -> void:
	# docs/sprites.md: Idle 600x100, Walk 800x100, Cast 900x100, Death 400x100.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.idle.sheet.get_size(), Vector2(600.0, 100.0))
	assert_eq(config.walk.sheet.get_size(), Vector2(800.0, 100.0))
	assert_eq(config.cast.sheet.get_size(), Vector2(900.0, 100.0))
	assert_eq(config.death.sheet.get_size(), Vector2(400.0, 100.0))


func test_the_clips_are_named_after_their_animation_state() -> void:
	var config := _build_valid_config()

	var clips := config.get_clips()

	assert_eq(clips.size(), 4)
	assert_same(clips[&"idle"], config.idle)
	assert_same(clips[&"walk"], config.walk)
	assert_same(clips[&"cast"], config.cast)
	assert_same(clips[&"death"], config.death)


func test_every_animation_state_has_a_clip_name() -> void:
	var names: Array[StringName] = []
	for state: PlayerMovement.AnimationState in PlayerMovement.AnimationState.values():
		names.append(WizardSpriteConfig.get_clip_name(state))

	assert_eq(names, [&"idle", &"walk", &"cast", &"death"] as Array[StringName])


func test_a_valid_config_has_no_problems() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_a_frame_size_or_scale_that_is_not_positive_is_rejected() -> void:
	var small := _build_valid_config()
	small.frame_size = 0
	var flat := _build_valid_config()
	flat.scale = 0.0

	assert_string_contains(" ".join(small.validate()), "frame_size")
	assert_string_contains(" ".join(flat.validate()), "scale")


func test_an_anchor_outside_the_frame_is_rejected() -> void:
	var left := _build_valid_config()
	left.anchor_px = Vector2(-1.0, 48.0)
	var below := _build_valid_config()
	below.anchor_px = Vector2(50.0, 101.0)

	assert_string_contains(" ".join(left.validate()), "anchor_px")
	assert_string_contains(" ".join(below.validate()), "anchor_px")


func test_an_anchor_on_the_edge_of_the_frame_is_valid() -> void:
	var corner := _build_valid_config()
	corner.anchor_px = Vector2(0.0, 0.0)
	var far_corner := _build_valid_config()
	far_corner.anchor_px = Vector2(100.0, 100.0)

	assert_eq(corner.validate(), [] as Array[String])
	assert_eq(far_corner.validate(), [] as Array[String])


func test_a_missing_clip_is_reported_with_its_name() -> void:
	for clip_name: String in ["idle", "walk", "cast", "death"]:
		var config := _build_valid_config()
		config.set(clip_name, null)

		assert_string_contains(" ".join(config.validate()), "%s fehlt" % clip_name, clip_name)


func test_a_broken_clip_is_reported_with_its_name() -> void:
	var config := _build_valid_config()
	config.walk.frames = [1, 9]

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "walk: frames[1]")


func test_a_release_frame_outside_the_cast_is_rejected() -> void:
	# Die Position in `cast.frames` (1-basiert): Der Cast hat 5 Bilder.
	for invalid_frame: int in [0, 6]:
		var config := _build_valid_config()
		config.cast_release_frame = invalid_frame

		assert_string_contains(
			" ".join(config.validate()), "cast_release_frame", "Bild %d" % invalid_frame
		)


func test_the_last_frame_of_the_cast_is_a_valid_release_frame() -> void:
	var config := _build_valid_config()
	config.cast_release_frame = 5

	assert_eq(config.validate(), [] as Array[String])


func test_a_negative_death_delay_or_threshold_or_deadzone_is_rejected() -> void:
	var delay := _build_valid_config()
	delay.death_result_delay_ms = -1
	var threshold := _build_valid_config()
	threshold.walk_threshold_px_per_s = -1.0
	var deadzone := _build_valid_config()
	deadzone.facing_deadzone_px = -1.0

	assert_string_contains(" ".join(delay.validate()), "death_result_delay_ms")
	assert_string_contains(" ".join(threshold.validate()), "walk_threshold_px_per_s")
	assert_string_contains(" ".join(deadzone.validate()), "facing_deadzone_px")


func test_a_death_delay_of_zero_is_valid() -> void:
	# Das Ergebnis erscheint dann sofort (BossGame.beginDefeat prüft `<= 0`).
	var config := _build_valid_config()
	config.death_result_delay_ms = 0

	assert_eq(config.validate(), [] as Array[String])


func test_a_hitbox_radius_that_is_not_positive_is_rejected() -> void:
	for invalid_radius: float in [0.0, -6.0, NAN]:
		var config := _build_valid_config()
		config.hitbox_radius_px = invalid_radius

		assert_string_contains(
			" ".join(config.validate()), "hitbox_radius_px", "%s" % invalid_radius
		)


func test_debug_marker_sizes_that_are_not_positive_are_rejected() -> void:
	var marker := _build_valid_config()
	marker.debug_marker_radius_px = 0.0
	var line := _build_valid_config()
	line.debug_line_width_px = 0.0

	assert_string_contains(" ".join(marker.validate()), "debug_marker_radius_px")
	assert_string_contains(" ".join(line.validate()), "debug_line_width_px")
