extends GutTest

# Portiert aus warlock.config.ts (WARLOCK_CONFIG, TheIdle, game/bosses/warlock/), ohne TS-Test (die
# Referenz hat keinen). Alle Werte der Referenz, jeder einzeln editierbar (Regel 8): Körper, Hitbox,
# Clips, Geschoss, Welle, Feuersäulen, Lebensleiste, Debug-Farben. Nicht übernommen (siehe
# docs/migration/NOTES.md): `assetsPath` und `files` (die Datei ist die `Texture2D` des Clips),
# `animations.*.frameCount` (die Bildzahl ist die Länge der Bildliste), `pillar.hitbox.shape`
# ("ellipse", die einzige Form), `debug.showHitboxes` (ein gemeinsamer Schalter für alles Debug).
# Neu als Config-Wert (stand fest im Code): `stationary_speed_threshold` 1, `wave_glow_alpha` 0,5,
# `wave_glow_width_factor` 1,8, `debug_line_width_px` 2. Neu ohne Entsprechung: der `death`-Clip.
# Die Prüfungen von `validate()` stehen in `test_warlock_visual_config_validation.gd`.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# der Referenz. Die Sheets sind die der Referenz (docs/sprites.md): Die Tests prüfen Größe und
# Bildzahl der echten Dateien.

const CONFIG_DIRECTORY: String = "res://src/config"
const VISUAL_CONFIG_PATH: String = "res://src/config/warlock_visual_config.tres"


func _load_real_config() -> WarlockVisualConfig:
	var config := load(VISUAL_CONFIG_PATH) as WarlockVisualConfig
	assert_not_null(config, "%s lässt sich nicht laden" % VISUAL_CONFIG_PATH)
	return config


func _assert_color_close(actual: Color, expected: Color, message: String) -> void:
	assert_true(actual.is_equal_approx(expected), "%s: %s statt %s" % [message, actual, expected])


func test_all_warlock_visual_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, WarlockVisualConfig)

	assert_gt(all_configs.size(), 0, "Keine WarlockVisualConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as WarlockVisualConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_body_and_hitbox_values_of_the_reference() -> void:
	# frameSize 100; boss: scale 5, anchorPx (50, 46), facing "movement", hitbox { radiusPx 11,
	# offsetXPx 0, offsetYPx 0 }; hurt.cooldownMs 600.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.frame_size, 100)
	assert_eq(config.scale, 5.0)
	assert_eq(config.anchor_px, Vector2(50.0, 46.0))
	assert_eq(config.facing, WarlockVisualConfig.FacingMode.MOVEMENT)
	assert_eq(config.hitbox_radius_px, 11.0)
	assert_eq(config.hitbox_offset_px, Vector2.ZERO)
	assert_eq(config.hurt_cooldown_ms, 600.0)
	assert_eq(config.stationary_speed_threshold, 1.0)


func test_the_real_config_has_the_clips_of_the_reference() -> void:
	# animations: walk 8 Bilder 10 fps, cast 6 Bilder 12 fps, hurt 4 Bilder 14 fps. Die Referenz
	# schneidet jedes Sheet von Bild 1 bis frameCount; der Tod ist neu (Bilder 1-7, 8 fps).
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.walk.frames, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])
	assert_eq(config.walk.fps, 10.0)
	assert_true(config.walk.loop)
	assert_eq(config.cast.frames, [1, 2, 3, 4, 5, 6] as Array[int])
	assert_eq(config.cast.fps, 12.0)
	assert_false(config.cast.loop)
	assert_eq(config.hurt.frames, [1, 2, 3, 4] as Array[int])
	assert_eq(config.hurt.fps, 14.0)
	assert_false(config.hurt.loop)
	assert_eq(config.death.frames, [1, 2, 3, 4, 5, 6, 7] as Array[int])
	assert_eq(config.death.fps, 8.0)
	assert_false(config.death.loop)


func test_the_real_config_points_every_clip_at_the_right_sheet() -> void:
	# files: walk Warlock_Walk.png, cast Warlock_Attack02.png, hurt Warlock_Hurt.png, death
	# Warlock_Death.png (Geschoss: Bild 9), effects Warlock_Attack02_Effect.png (Welle und Säulen).
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.walk.sheet.resource_path, "res://assets/boss/Warlock_Walk.png")
	assert_eq(config.cast.sheet.resource_path, "res://assets/boss/Warlock_Attack02.png")
	assert_eq(config.hurt.sheet.resource_path, "res://assets/boss/Warlock_Hurt.png")
	assert_eq(config.death.sheet.resource_path, "res://assets/boss/Warlock_Death.png")
	assert_eq(config.projectile.sheet.resource_path, "res://assets/boss/Warlock_Death.png")
	var effects := "res://assets/boss/Warlock_Attack02_Effect.png"
	assert_eq(config.wave_sheet.resource_path, effects)
	assert_eq(config.pillar_warning.sheet.resource_path, effects)
	assert_eq(config.pillar_damage.sheet.resource_path, effects)
	assert_eq(config.pillar_fade_out.sheet.resource_path, effects)


func test_the_real_sheets_have_the_width_of_their_frames() -> void:
	# docs/sprites.md: Walk 800 px (8 Bilder), Attack02 600 (6), Hurt 400 (4), Death 1100 (11),
	# Effect 900 (9), alle 100 px hoch.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.walk.sheet.get_width(), 800)
	assert_eq(config.cast.sheet.get_width(), 600)
	assert_eq(config.hurt.sheet.get_width(), 400)
	assert_eq(config.death.sheet.get_width(), 1100)
	assert_eq(config.wave_sheet.get_width(), 900)
	for sheet: Texture2D in [config.walk.sheet, config.cast.sheet, config.wave_sheet]:
		assert_eq(sheet.get_height(), 100)


func test_the_real_config_has_the_projectile_and_wave_values_of_the_reference() -> void:
	# projectile { frame 9, scale 3, pivotPx (49.5, 48), rotationOffsetDeg 90 }; wave { frame 2,
	# sourceRect (48, 8, 3, 50), rotationOffsetDeg 0, tint null, glow false }.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.projectile.frames, [9] as Array[int])
	assert_eq(config.projectile_scale, 3.0)
	assert_eq(config.projectile_pivot_px, Vector2(49.5, 48.0))
	assert_eq(config.projectile_rotation_offset_deg, 90.0)
	assert_eq(config.wave_frame, 2)
	assert_eq(config.wave_source_rect, Rect2i(48, 8, 3, 50))
	assert_eq(config.wave_rotation_offset_deg, 0.0)
	assert_eq(config.wave_tint, Color.WHITE)
	assert_false(config.wave_glow)
	assert_eq(config.wave_glow_alpha, 0.5)
	assert_eq(config.wave_glow_width_factor, 1.8)


func test_the_real_config_has_the_pillar_values_of_the_reference() -> void:
	# pillar { scale 3, anchorPx (49.5, 54.5), frames { warning [3], damage [4, 5, 6, 7], fadeOut
	# [8, 9] }, damageFps 10, fadeOutFps 10, hitbox { radiusXPx 14, radiusYPx 5, offsetXPx 0,
	# offsetYPx 0, multiplier 1 } }.
	var config := _load_real_config()
	if config == null:
		return

	assert_eq(config.pillar_scale, 3.0)
	assert_eq(config.pillar_anchor_px, Vector2(49.5, 54.5))
	assert_eq(config.pillar_warning.frames, [3] as Array[int])
	assert_eq(config.pillar_damage.frames, [4, 5, 6, 7] as Array[int])
	assert_eq(config.pillar_damage.fps, 10.0)
	assert_true(config.pillar_damage.loop)
	assert_eq(config.pillar_fade_out.frames, [8, 9] as Array[int])
	assert_eq(config.pillar_fade_out.fps, 10.0)
	assert_false(config.pillar_fade_out.loop)
	assert_false(config.pillar_warning.loop)
	assert_eq(config.pillar_hitbox_radius_x_px, 14.0)
	assert_eq(config.pillar_hitbox_radius_y_px, 5.0)
	assert_eq(config.pillar_hitbox_offset_px, Vector2.ZERO)
	assert_eq(config.pillar_hitbox_multiplier, 1.0)


func test_the_real_config_has_the_health_bar_values_of_the_reference() -> void:
	# healthBar { width 70, height 7, offsetY 100, cornerRadius 4, backgroundColor 0x000000,
	# backgroundAlpha 0.35, fillColor 0xb33a3a }. Bewusst anders (docs/migration/NOTES.md): Der
	# Balken ist dicker (120 x 18, Ecken 6) und zeigt das Leben als Zahl; Lage und Farben bleiben.
	var config := _load_real_config()
	if config == null:
		return
	var bar := config.health_bar

	assert_eq(bar.width, 120.0)
	assert_eq(bar.height, 18.0)
	assert_eq(bar.offset_y, 100.0)
	assert_eq(bar.corner_radius, 6.0)
	assert_true(bar.shows_value)
	_assert_color_close(bar.background_color, Color(0.0, 0.0, 0.0, 0.35), "Hintergrund")
	_assert_color_close(bar.fill_color, Color8(0xb3, 0x3a, 0x3a), "Füllung")


func test_the_real_config_has_the_debug_and_unused_values_of_the_reference() -> void:
	# DEBUG_COLOR: boss 0x00ff00, player 0x00ffff, projectile 0xffff00, wave 0xff00ff,
	# pillarWarning 0xffe066, pillarDamage 0xff3333, alle mit Alpha 0,9 und Breite 2.
	# Nicht benutzt: cast.releaseFrame 4, cast.syncAbilityToReleaseFrame true,
	# pillar.displayName "Feuersäulen".
	var config := _load_real_config()
	if config == null:
		return

	_assert_color_close(config.debug_boss_color, Color(0.0, 1.0, 0.0, 0.9), "boss")
	_assert_color_close(config.debug_player_color, Color(0.0, 1.0, 1.0, 0.9), "player")
	_assert_color_close(config.debug_projectile_color, Color(1.0, 1.0, 0.0, 0.9), "projectile")
	_assert_color_close(config.debug_wave_color, Color(1.0, 0.0, 1.0, 0.9), "wave")
	_assert_color_close(
		config.debug_pillar_warning_color,
		Color(0xff / 255.0, 0xe0 / 255.0, 0x66 / 255.0, 0.9),
		"pillar warning"
	)
	_assert_color_close(
		config.debug_pillar_damage_color, Color(1.0, 0.2, 0.2, 0.9), "pillar damage"
	)
	assert_eq(config.debug_line_width_px, 2.0)
	assert_eq(config.cast_release_frame, 4)
	assert_true(config.cast_sync_ability_to_release_frame)
	assert_eq(config.pillar_display_name, "Feuersäulen")


func test_the_durations_follow_from_the_frames_and_fps_of_the_reference() -> void:
	# CAST_DURATION_MS = 6 / 12 * 1000 = 500, HURT_DURATION_MS = 4 / 14 * 1000 = 285,714,
	# PILLAR_FADE_OUT_DURATION_MS = 2 / 10 * 1000 = 200.
	var config := _load_real_config()
	if config == null:
		return

	assert_almost_eq(config.get_cast_duration_ms(), 500.0, 0.0001)
	assert_almost_eq(config.get_hurt_duration_ms(), 285.714286, 0.0001)
	assert_almost_eq(config.get_pillar_fade_out_duration_ms(), 200.0, 0.0001)


func test_the_durations_follow_the_clips_of_the_config() -> void:
	var config := WarlockFixture.build_visual_config()
	config.cast.fps = 6.0
	config.hurt.frames = [1, 2] as Array[int]
	config.pillar_fade_out.frames = [8, 9, 8, 9] as Array[int]

	assert_almost_eq(config.get_cast_duration_ms(), 1000.0, 0.0001)
	assert_almost_eq(config.get_hurt_duration_ms(), 142.857143, 0.0001)
	assert_almost_eq(config.get_pillar_fade_out_duration_ms(), 400.0, 0.0001)


func test_the_body_clips_carry_the_names_of_their_animations() -> void:
	var config := WarlockFixture.build_visual_config()

	var clips := config.get_body_clips()

	assert_eq(clips.size(), 4)
	assert_same(clips[&"walk"], config.walk)
	assert_same(clips[&"cast"], config.cast)
	assert_same(clips[&"hurt"], config.hurt)
	assert_same(clips[&"death"], config.death)


func test_the_effect_clips_carry_the_names_of_their_animations() -> void:
	var config := WarlockFixture.build_visual_config()

	var clips := config.get_effect_clips()

	assert_eq(clips.size(), 4)
	assert_same(clips[&"projectile"], config.projectile)
	assert_same(clips[&"pillar_warning"], config.pillar_warning)
	assert_same(clips[&"pillar_damage"], config.pillar_damage)
	assert_same(clips[&"pillar_fade_out"], config.pillar_fade_out)


func test_the_real_clips_build_into_sprite_frames() -> void:
	# Jeder Clip der echten Config lässt sich zu `SpriteFrames` bauen (Bildzahl wie die Bildliste).
	var config := _load_real_config()
	if config == null:
		return

	var body := SpriteFramesBuilder.build(config.get_body_clips(), config.frame_size)
	var effects := SpriteFramesBuilder.build(config.get_effect_clips(), config.frame_size)

	assert_eq(body.get_frame_count(&"walk"), 8)
	assert_eq(body.get_frame_count(&"cast"), 6)
	assert_eq(body.get_frame_count(&"hurt"), 4)
	assert_eq(body.get_frame_count(&"death"), 7)
	assert_eq(effects.get_frame_count(&"projectile"), 1)
	assert_eq(effects.get_frame_count(&"pillar_warning"), 1)
	assert_eq(effects.get_frame_count(&"pillar_damage"), 4)
	assert_eq(effects.get_frame_count(&"pillar_fade_out"), 2)
