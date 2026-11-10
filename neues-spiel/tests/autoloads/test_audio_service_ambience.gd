extends AudioServiceTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 2.5 und 8): Ambiente-Loops und das Leiserwerden im
# Pausenmenü.

# --- Ambiente ---


func test_set_ambience_starts_the_loop_of_the_scene() -> void:
	var ambience_def := _add_ambience(AmbienceScene.Id.DUNGEON)
	ambience_def.volume_db = -10.0
	_start_service()

	_service.set_ambience(AmbienceScene.Id.DUNGEON)
	await wait_frames(3)

	var ambience_player: AudioStreamPlayer = _service._ambience_players[
		_service._active_ambience_index
	]
	assert_eq(_service.get_current_ambience_scene(), AmbienceScene.Id.DUNGEON)
	assert_eq(ambience_player.stream, ambience_def.stream)
	assert_true(ambience_player.playing)
	assert_eq(ambience_player.bus, &"Ambience")
	assert_almost_eq(ambience_player.volume_db, -10.0, 0.01)


func test_changing_the_scene_changes_the_stream() -> void:
	var dungeon_def := _add_ambience(AmbienceScene.Id.DUNGEON)
	var boss_def := _add_ambience(AmbienceScene.Id.BOSS_WARLOCK)
	_start_service()
	_service.set_ambience(AmbienceScene.Id.DUNGEON)

	_service.set_ambience(AmbienceScene.Id.BOSS_WARLOCK)
	await wait_frames(3)

	var active_player: AudioStreamPlayer = _service._ambience_players[
		_service._active_ambience_index
	]
	assert_eq(active_player.stream, boss_def.stream)
	assert_ne(active_player.stream, dungeon_def.stream)
	var old_player: AudioStreamPlayer = _service._ambience_players[
		1 - _service._active_ambience_index
	]
	assert_false(old_player.playing)


func test_the_scene_none_fades_the_ambience_out() -> void:
	_add_ambience(AmbienceScene.Id.DUNGEON)
	_start_service()
	_service.set_ambience(AmbienceScene.Id.DUNGEON)

	_service.set_ambience(AmbienceScene.Id.NONE)
	await wait_frames(3)

	assert_false(
		(_service._ambience_players[_service._active_ambience_index] as AudioStreamPlayer).playing
	)
	assert_eq(_service.get_current_ambience_scene(), AmbienceScene.Id.NONE)


func test_a_scene_without_a_file_stays_silent_without_an_error() -> void:
	var silent_def := AmbienceDef.new()
	silent_def.scene = AmbienceScene.Id.JEWELER
	_config.ambiences.append(silent_def)
	_start_service()

	_service.set_ambience(AmbienceScene.Id.JEWELER)

	assert_eq(_service.get_current_ambience_scene(), AmbienceScene.Id.JEWELER)
	for ambience_player: AudioStreamPlayer in _service._ambience_players:
		assert_false(ambience_player.playing)


func test_the_same_scene_twice_does_not_restart_the_loop() -> void:
	_add_ambience(AmbienceScene.Id.DUNGEON)
	_start_service()
	_service.set_ambience(AmbienceScene.Id.DUNGEON)
	var index_before: int = _service._active_ambience_index

	_service.set_ambience(AmbienceScene.Id.DUNGEON)

	assert_eq(_service._active_ambience_index, index_before)


func test_the_pause_menu_ducks_the_ambience_and_restores_it() -> void:
	var ambience_def := _add_ambience(AmbienceScene.Id.DUNGEON)
	ambience_def.volume_db = -10.0
	_config.pause_ambience_volume_db = -8.0
	_config.pause_ducking_fade_ms = 0
	_start_service()
	_service.set_ambience(AmbienceScene.Id.DUNGEON)
	await wait_frames(3)
	var ambience_player: AudioStreamPlayer = _service._ambience_players[
		_service._active_ambience_index
	]

	_service.set_paused_ducking(true)
	await wait_frames(3)
	assert_almost_eq(ambience_player.volume_db, -18.0, 0.01)

	_service.set_paused_ducking(false)
	await wait_frames(3)
	assert_almost_eq(ambience_player.volume_db, -10.0, 0.01)
