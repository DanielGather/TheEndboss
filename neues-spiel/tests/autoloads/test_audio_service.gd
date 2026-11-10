extends AudioServiceTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 2.5 und 8): `play` führt die Entscheidungen des
# `VoiceLimiter` aus.

# --- Registrierung ---


func test_the_audio_service_is_registered_as_an_autoload() -> void:
	var registered_service := get_tree().root.get_node_or_null("AudioService") as AudioServiceScript

	assert_not_null(registered_service, "AudioService fehlt in [autoload] von project.godot")
	assert_eq(registered_service.process_mode, Node.PROCESS_MODE_ALWAYS)


# --- play ---


func test_a_configured_event_plays_on_its_bus_with_its_values() -> void:
	var event_def := _add_event(SoundEvent.Id.BLINK)
	event_def.bus = AudioBus.Id.UI
	event_def.volume_db = -6.0
	event_def.pitch_min = 1.1
	event_def.pitch_max = 1.1
	_start_service()

	_service.play(SoundEvent.Id.BLINK)

	var voice_player: AudioStreamPlayer = _service._voice_players[0]
	assert_true(voice_player.playing)
	assert_eq(voice_player.bus, &"Ui")
	assert_eq(voice_player.volume_db, -6.0)
	assert_almost_eq(voice_player.pitch_scale, 1.1, 0.0001)
	assert_eq(_service._limiter.get_voice_count(), 1)


func test_disabled_plays_nothing_and_builds_no_players() -> void:
	_add_event(SoundEvent.Id.BLINK)
	_config.enabled = false
	_start_service()

	_service.play(SoundEvent.Id.BLINK)
	_service.set_ambience(AmbienceScene.Id.DUNGEON)

	assert_eq(_service._voice_players.size(), 0)
	assert_eq(_service.get_current_ambience_scene(), AmbienceScene.Id.NONE)


func test_an_event_without_an_entry_is_silent_without_an_error() -> void:
	_start_service()

	_service.play(SoundEvent.Id.BOSS_APPEAR)

	assert_eq(_service._limiter.get_voice_count(), 0)


func test_an_event_with_an_empty_stream_list_is_silent_without_an_error() -> void:
	_add_event(SoundEvent.Id.BLINK, false)
	_start_service()

	_service.play(SoundEvent.Id.BLINK)

	assert_eq(_service._limiter.get_voice_count(), 0)


func test_a_missing_config_plays_nothing() -> void:
	_service.setup(null, RandomNumberGenerator.new())

	_service.play(SoundEvent.Id.BLINK)

	assert_eq(_service._voice_players.size(), 0)


func test_the_event_limit_skips_further_plays() -> void:
	var event_def := _add_event(SoundEvent.Id.BLINK)
	event_def.max_voices = 1
	_start_service()

	_service.play(SoundEvent.Id.BLINK)
	_service.play(SoundEvent.Id.BLINK)

	assert_eq(_service._limiter.get_voice_count(), 1)


func test_steal_oldest_replaces_the_voice_and_keeps_the_count() -> void:
	var event_def := _add_event(SoundEvent.Id.BLINK)
	event_def.max_voices = 1
	event_def.when_full = SoundEventDef.WhenFull.STEAL_OLDEST
	_start_service()

	_service.play(SoundEvent.Id.BLINK)
	_service.play(SoundEvent.Id.BLINK)

	assert_eq(_service._limiter.get_voice_count(), 1)
	assert_true((_service._voice_players[0] as AudioStreamPlayer).playing)


func test_a_voice_that_finished_makes_room_again() -> void:
	var event_def := _add_event(SoundEvent.Id.BLINK)
	event_def.max_voices = 1
	_start_service()
	_service.play(SoundEvent.Id.BLINK)

	(_service._voice_players[0] as AudioStreamPlayer).finished.emit()

	assert_eq(_service._limiter.get_voice_count(), 0)
	_service.play(SoundEvent.Id.BLINK)
	assert_eq(_service._limiter.get_voice_count(), 1)


func test_two_events_use_two_different_players() -> void:
	_add_event(SoundEvent.Id.BLINK)
	_add_event(SoundEvent.Id.FIREBALL_CAST)
	_start_service()

	_service.play(SoundEvent.Id.BLINK)
	_service.play(SoundEvent.Id.FIREBALL_CAST)

	assert_true((_service._voice_players[0] as AudioStreamPlayer).playing)
	assert_true((_service._voice_players[1] as AudioStreamPlayer).playing)


func test_max_length_fades_the_voice_out_and_frees_it() -> void:
	var event_def := _add_event(SoundEvent.Id.BLINK)
	event_def.max_length_ms = 30
	event_def.fade_out_ms = 10
	_start_service()
	_service.play(SoundEvent.Id.BLINK)

	await wait_seconds(0.3)

	assert_eq(_service._limiter.get_voice_count(), 0)
	assert_false((_service._voice_players[0] as AudioStreamPlayer).playing)


func test_muted_plays_nothing() -> void:
	_add_event(SoundEvent.Id.BLINK)
	_start_service()
	_service.apply_settings(_service.get_settings().with_muted(true))

	_service.play(SoundEvent.Id.BLINK)

	assert_eq(_service._limiter.get_voice_count(), 0)
