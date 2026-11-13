extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 8.1 und 9.2): die Optik des
# Seelenhirten. Clips und Bildzahlen der Sheets (Idle 6, Walk 8, Attack01 9, Attack02 15,
# Attack03 16, Hurt 4, Death 4), Anker (50, 45) nach Daniels Messung (docs/sprites.md), Skalierung
# 5, Mündung (+30, +8), und die Optik des Grabfelds.


func _config() -> SoulShepherdVisualConfig:
	return SoulShepherdFixture.visual_config()


func _frames(first: int, last: int) -> Array[int]:
	var frames: Array[int] = []
	for frame in range(first, last + 1):
		frames.append(frame)
	return frames


func test_every_visual_config_is_valid() -> void:
	var configs := ResourceScan.load_all_of_class("res://src/config", SoulShepherdVisualConfig)

	assert_gt(configs.size(), 0)
	for config: SoulShepherdVisualConfig in configs:
		assert_eq(config.validate(), [] as Array[String], config.resource_path)


func test_body_values_are_those_of_the_sprite_measurement() -> void:
	var config := _config()

	assert_eq(config.frame_size, 100)
	assert_eq(config.scale, 5.0)
	assert_eq(config.anchor_px, Vector2(50.0, 45.0))
	assert_eq(config.muzzle_px, Vector2(30.0, 8.0))
	assert_eq(config.hurt_cooldown_ms, 600.0)


func test_the_clips_are_those_of_the_prd() -> void:
	var config := _config()

	assert_eq(config.idle.frames, _frames(1, 6))
	assert_eq(config.idle.fps, 6.0)
	assert_eq(config.walk.frames, _frames(1, 8))
	assert_eq(config.walk.fps, 10.0)
	assert_eq(config.throw.frames, _frames(1, 9))
	assert_eq(config.throw.fps, 14.0)
	assert_false(config.throw.loop)
	assert_eq(config.throw_release_frame, 6)
	assert_eq(config.cast.frames, _frames(1, 15))
	assert_eq(config.cast.fps, 12.0)
	assert_eq(config.cast_release_frame, 12)
	assert_eq(config.channel.frames, _frames(9, 11))
	assert_eq(config.channel.fps, 6.0)
	assert_eq(config.teleport_out.frames, _frames(3, 8))
	assert_eq(config.teleport_in.frames, _frames(9, 11))
	assert_eq(config.hurt.frames, _frames(1, 4))
	assert_eq(config.hurt.fps, 14.0)
	assert_eq(config.death.frames, _frames(1, 4))
	assert_eq(config.death.fps, 6.0)
	assert_false(config.death.loop)


func test_every_clip_lies_within_its_sheet() -> void:
	# Bildzahl = Breite des Sheets durch 100; `SpriteClipDef.validate` prüft das je Clip.
	var expected_sheet_frames: Dictionary[StringName, int] = {
		&"idle": 6,
		&"walk": 8,
		&"throw": 9,
		&"cast": 15,
		&"channel": 15,
		&"teleport_out": 16,
		&"teleport_in": 16,
		&"hurt": 4,
		&"death": 4,
	}
	var clips := _config().get_body_clips()

	assert_eq(clips.size(), expected_sheet_frames.size())
	for clip_name in expected_sheet_frames:
		var clip := clips[clip_name]
		assert_eq(int(clip.sheet.get_width() / 100.0), expected_sheet_frames[clip_name], clip_name)
		assert_lte(clip.frames.max(), expected_sheet_frames[clip_name], clip_name)


func test_the_spear_leaves_the_hand_at_the_release_frame() -> void:
	# Bild 6 bei 14 fps: 5 Bilder davor = 357,14 ms; der ganze Wurf 9 Bilder = 642,86 ms.
	var config := _config()

	assert_almost_eq(config.get_throw_release_delay_ms(), 5.0 / 14.0 * 1000.0, 0.001)
	assert_almost_eq(config.get_throw_duration_ms(), 9.0 / 14.0 * 1000.0, 0.001)
	assert_almost_eq(config.get_hurt_duration_ms(), 4.0 / 14.0 * 1000.0, 0.001)


func test_the_muzzle_is_mirrored_with_the_facing() -> void:
	var config := _config()

	assert_eq(config.get_muzzle_offset(true), Vector2(150.0, 40.0))
	assert_eq(config.get_muzzle_offset(false), Vector2(-150.0, 40.0))


func test_a_release_frame_outside_the_clip_is_rejected() -> void:
	var config := _config()
	config.throw_release_frame = 10

	assert_string_contains(" ".join(config.validate()), "throw_release_frame")


func test_a_missing_clip_is_rejected() -> void:
	var config := _config()
	config.idle = null

	assert_string_contains(" ".join(config.validate()), "idle fehlt")


func test_the_grave_field_look_is_valid_and_uses_the_colours_of_the_prd() -> void:
	var look := _config().grave_field_look

	assert_eq(look.validate(), [] as Array[String])
	assert_eq(look.warning_color, Color("ff3b6b"))
	assert_eq(look.warning_dark_color, Color("5a0f2e"))
	assert_eq(look.active_center_color, Color("0f6e7a"))
	assert_eq(look.active_rim_color, Color("3fe0c5"))
	assert_eq(look.flash_scale, 1.08)
	assert_eq(look.flash_ms, 120.0)
	assert_eq(look.fade_out_s, 0.5)


func test_the_soul_looks_use_the_ghostfire_and_the_colours_of_the_prd() -> void:
	var config := _config()
	var soul := config.soul_look
	var portal := config.portal_look
	var status := config.status_look

	assert_eq(soul.validate(), [] as Array[String])
	assert_eq(portal.validate(), [] as Array[String])
	assert_eq(status.validate(), [] as Array[String])
	assert_eq(soul.flying.frames, _frames(1, 6))
	assert_eq(soul.flying.fps, 8.0)
	assert_eq(soul.death.frames, _frames(1, 6))
	assert_false(soul.death.loop)
	assert_eq(soul.tint, Color("3fe0c5"))
	assert_eq(soul.call_line_alpha, 0.35)
	assert_eq(soul.arrival_ring_ms, 250.0)
	assert_eq(soul.arrival_shake_px, 3.0)
	assert_eq(portal.start_radius, 10.0)
	assert_eq(portal.end_radius, 46.0)
	assert_eq(portal.disc_alpha, 0.6)
	assert_eq(portal.emerge_ms, 200.0)
	assert_eq(status.soulburn_color, Color("9a6bff"))
	assert_eq(status.soulburn_badge_format, "%d")
	assert_not_null(status.badge_font)
	assert_gt(status.badge_ring_width, 0.0)


func test_the_harvest_and_anchor_looks_use_the_values_of_the_prd() -> void:
	var config := _config()
	var harvest := config.harvest_look
	var anchor := config.anchor_look

	assert_eq(harvest.validate(), [] as Array[String])
	assert_eq(anchor.validate(), [] as Array[String])
	assert_eq(harvest.immune_text, "Immun")
	assert_eq(harvest.immune_ring_radius, 80.0)
	assert_eq(harvest.immune_color, Color("cfe8ff"))
	assert_eq(harvest.cast_danger_from, 0.75)
	assert_almost_eq(harvest.tint_color.a, 0.45, 0.001)
	assert_eq(harvest.last_seconds, 3.0)
	assert_eq(harvest.last_seconds_shake_px, 2.0)
	assert_eq(harvest.complete_flash_ms, 150.0)
	assert_eq(harvest.interrupt_fade_ms, 400.0)
	assert_eq(harvest.exhausted_brightness, 0.55)
	assert_eq(harvest.exhausted_fps, 3.0)
	assert_eq(harvest.exhausted_text, "Erschöpft")
	assert_eq(anchor.crystal_size, Vector2(44.0, 84.0))
	assert_eq(anchor.hover_px, 4.0)
	assert_eq(anchor.hover_s, 1.2)
	assert_eq(anchor.hit_flash_ms, 80.0)
	assert_eq(anchor.warning_s, 1.0)
	assert_eq(anchor.appear_ms, 300.0)
	assert_eq(anchor.band_fade_ms, 200.0)
	assert_eq(anchor.destroy_shake_px, 2.0)


func test_bad_soul_look_values_are_rejected() -> void:
	var config := _config()
	config.soul_look = config.soul_look.duplicate() as SoulLook
	config.soul_look.call_line_alpha = 2.0
	config.portal_look = null

	var problems := " ".join(config.validate())
	assert_string_contains(problems, "soul_look: call_line_alpha")
	assert_string_contains(problems, "portal_look fehlt")


func test_a_grave_field_look_with_bad_values_is_rejected() -> void:
	var look := _config().grave_field_look.duplicate() as GraveFieldLook
	look.fill_alpha = 1.5
	look.particle_amount = -1
	look.flash_ms = 0.0

	var problems := " ".join(look.validate())
	assert_string_contains(problems, "fill_alpha")
	assert_string_contains(problems, "particle_amount")
	assert_string_contains(problems, "flash_ms")


func test_the_shield_bearer_clips_are_those_of_the_prd_and_lie_within_their_sheets() -> void:
	# Black Knight_B: Walk 8, Idle 6, Block 4, Death 4 Bilder; Skalierung 4, Anker (50, 47).
	var look := _config().shield_bearer_look
	var expected_sheet_frames: Dictionary[StringName, int] = {
		&"walk": 8,
		&"idle": 6,
		&"block": 4,
		&"death": 4,
	}

	assert_eq(look.validate(), [] as Array[String])
	assert_eq(look.scale, 4.0)
	assert_eq(look.anchor_px, Vector2(50.0, 47.0))
	assert_eq(look.walk.frames, _frames(1, 8))
	assert_eq(look.walk.fps, 10.0)
	assert_true(look.walk.loop)
	assert_eq(look.idle.frames, _frames(1, 6))
	assert_eq(look.idle.fps, 6.0)
	assert_eq(look.block.frames, _frames(1, 4))
	assert_eq(look.block.fps, 16.0)
	assert_false(look.block.loop)
	assert_eq(look.death.frames, _frames(1, 4))
	assert_eq(look.death.fps, 8.0)
	assert_false(look.death.loop)
	var clips := look.get_clips()
	for clip_name in expected_sheet_frames:
		var clip := clips[clip_name]
		assert_eq(int(clip.sheet.get_width() / 100.0), expected_sheet_frames[clip_name], clip_name)
		assert_lte(clip.frames.max(), expected_sheet_frames[clip_name], clip_name)


func test_the_cage_look_uses_the_values_of_the_prd() -> void:
	var look := _config().cage_look

	assert_eq(look.validate(), [] as Array[String])
	assert_eq(look.announce_spike_count, 12)
	assert_eq(look.announce_start_radius, 140.0)
	assert_eq(look.spike_count, 12)
	assert_eq(look.grow_ms, 150.0)
	assert_eq(look.bone_color, Color("ece6d2"))
	assert_eq(look.bone_outline_color, Color("8f8a78"))
	assert_eq(look.fuse_ring_color, Color("ff3b6b"))
	assert_eq(look.fuse_fill_color, Color("5a0f2e"))
	assert_eq(look.fuse_blink_last_s, 1.0)
	assert_eq(look.pillar_ms, 200.0)
	assert_eq(look.blast_shake_px, 5.0)
	assert_eq(look.collapse_ms, 200.0)


func test_the_shield_bearer_look_uses_the_values_of_the_prd() -> void:
	var look := _config().shield_bearer_look

	assert_eq(look.spawn_color, Color("ece6d2"))
	assert_eq(look.block_arc_color, Color.WHITE)
	assert_eq(look.block_arc_ms, 100.0)
	assert_false(look.show_guard_line)


func test_bad_cage_and_bearer_look_values_are_rejected() -> void:
	var config := _config()
	var cage := config.cage_look.duplicate() as CageLook
	cage.spike_count = 2
	cage.fuse_fill_max_alpha = 1.5
	cage.grow_ms = 0.0
	cage.break_amount = -1
	var bearer := config.shield_bearer_look.duplicate() as ShieldBearerLook
	bearer.block = null
	bearer.spawn_fill_alpha = -0.1
	bearer.block_arc_ms = 0.0
	config.cage_look = cage
	config.shield_bearer_look = bearer

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "cage_look: spike_count")
	assert_string_contains(problems, "cage_look: fuse_fill_max_alpha")
	assert_string_contains(problems, "cage_look: grow_ms")
	assert_string_contains(problems, "cage_look: break_amount")
	assert_string_contains(problems, "shield_bearer_look: block fehlt")
	assert_string_contains(problems, "shield_bearer_look: spawn_fill_alpha")
	assert_string_contains(problems, "shield_bearer_look: block_arc_ms")


func test_the_berserk_look_is_red() -> void:
	var status := _config().status_look

	assert_eq(status.berserk_body_color, Color(1.0, 0.45, 0.45))
	assert_eq(status.berserk_cast_bar.fill_color, Color("ff1e3c"))
	assert_eq(status.berserk_tint_color, Color(Color("7a0f1e"), 0.45))
	assert_eq(status.berserk_shake_px, 6.0)
	assert_eq(status.berserk_shake_ms, 400.0)
	assert_eq(status.berserk_flash_ms, 150.0)


func test_bad_berserk_look_values_are_rejected() -> void:
	var config := _config()
	var status := config.status_look.duplicate() as StatusLook
	status.berserk_cast_bar = null
	status.berserk_flash_ms = 0.0
	status.berserk_shake_px = -1.0
	config.status_look = status

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "status_look: berserk_cast_bar fehlt")
	assert_string_contains(problems, "status_look: berserk_flash_ms")
	assert_string_contains(problems, "status_look: berserk_shake_px")
