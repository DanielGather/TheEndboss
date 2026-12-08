extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 2.3 und 8, Regel 8): Die echte `audio_config.tres` lädt und
# ist gültig; Fehlfälle erzeugen je eine Meldung.

const AUDIO_CONFIG_PATH: String = "res://src/config/audio/audio_config.tres"


func _build_event_def(event: SoundEvent.Id) -> SoundEventDef:
	var event_def := SoundEventDef.new()
	event_def.event = event
	return event_def


func _build_ambience_def(scene: AmbienceScene.Id) -> AmbienceDef:
	var ambience_def := AmbienceDef.new()
	ambience_def.scene = scene
	return ambience_def


func test_the_audio_config_file_loads_and_is_valid() -> void:
	var config := load(AUDIO_CONFIG_PATH) as AudioConfig

	assert_not_null(config)
	assert_eq(config.validate(), [])


func test_only_level_up_two_bosses_and_the_loot_events_have_files_for_now() -> void:
	# Seelenhirte, Etappe 7: sechs neue Ereignisse, vorerst mit Dateien aus der Auswahl belegt
	# (Daniel prüft, ob sie passen). PRD_Beute_Fortschrittskette 10: die legendäre Karte und sechs
	# Beute-Ereignisse (Goblin, Truhe, seltene Beute), ebenso vorläufig aus der Auswahl. Archivar
	# (PRD Boss4_Archivar 13): 16 Ereignisse, auch vorläufig. Elemente und Zustände (Etappe 7a):
	# Kälte, Schock, Einfrieren, Zerspringen, Blitzeinschlag und Lauffeuer aus der Auswahl; der
	# Brand hat noch keine Datei. Kettenblitz/Pulsschlag (Etappe 6): Treffer und Krit des Blitzes,
	# Wurf und Krit des Pulses aus vorhandenen Dateien; Wurf des Blitzes und Treffer des Pulses
	# bleiben still. Verderben (Barriere/Schwarzglut/Verderben Etappe 9): sechs Töne des Fensters und
	# das Verpuffen eines ausgefallenen Wurfs, vorläufig aus vorhandenen Dateien. Zauber, Auslöser
	# und Runenwörter (Etappe 5): Zersplittern der Lanze, Anbrennen und Weißglut des Strahls,
	# Opferglut der Geister und die Explosion der Mine vorläufig aus vorhandenen Dateien; Wurf der
	# Lanze, Stoß und Neubildung der Geister, Legen und Scharfwerden der Mine bleiben still.
	var config := load(AUDIO_CONFIG_PATH) as AudioConfig

	var events_with_sound: Array[SoundEvent.Id] = []
	for event_def in config.events:
		if event_def.has_sound():
			events_with_sound.append(event_def.event)

	assert_eq(
		events_with_sound,
		(
			[
				SoundEvent.Id.LEVEL_UP,
				SoundEvent.Id.LEGENDARY_CARD,
				SoundEvent.Id.SOUL_PORTAL,
				SoundEvent.Id.SOUL_ARRIVED,
				SoundEvent.Id.ANCHOR_DESTROYED,
				SoundEvent.Id.CAGE_CLOSED,
				SoundEvent.Id.CAGE_BLAST,
				SoundEvent.Id.CAST_ALMOST_FULL,
				SoundEvent.Id.GOBLIN_SPAWN,
				SoundEvent.Id.GOBLIN_ESCAPE,
				SoundEvent.Id.CHEST_DROP,
				SoundEvent.Id.CHEST_COLLECT,
				SoundEvent.Id.CHEST_OPEN,
				SoundEvent.Id.RARE_DROP,
				SoundEvent.Id.ARCHIVIST_RUNE_LIT,
				SoundEvent.Id.ARCHIVIST_RUNE_REVERSE,
				SoundEvent.Id.ARCHIVIST_RUNE_WAVE,
				SoundEvent.Id.ARCHIVIST_MIRROR_UP,
				SoundEvent.Id.ARCHIVIST_MIRROR_REFLECT,
				SoundEvent.Id.ARCHIVIST_SIGN_SHOWN,
				SoundEvent.Id.ARCHIVIST_CRYSTAL_BROKEN,
				SoundEvent.Id.ARCHIVIST_SIGIL_COLLAPSE,
				SoundEvent.Id.ARCHIVIST_SEAL_HIT,
				SoundEvent.Id.ARCHIVIST_SEAL_BROKEN,
				SoundEvent.Id.ARCHIVIST_PLATE_CRACK,
				SoundEvent.Id.ARCHIVIST_FALL,
				SoundEvent.Id.ARCHIVIST_CORRIDOR_PATTERN,
				SoundEvent.Id.ARCHIVIST_MAZE_EXIT,
				SoundEvent.Id.ARCHIVIST_LANTERN_LIT,
				SoundEvent.Id.ARCHIVIST_ENRAGE_TICK,
				SoundEvent.Id.CONDITION_CHILL,
				SoundEvent.Id.CONDITION_SHOCK,
				SoundEvent.Id.ENEMY_FROZEN,
				SoundEvent.Id.FREEZE_SHATTER,
				SoundEvent.Id.SHOCK_STRIKE,
				SoundEvent.Id.BURN_SPREAD,
				SoundEvent.Id.CHAIN_LIGHTNING_HIT,
				SoundEvent.Id.CHAIN_LIGHTNING_CRIT,
				SoundEvent.Id.PULSE_CAST,
				SoundEvent.Id.PULSE_CRIT,
				SoundEvent.Id.BARRIER_BROKEN,
				SoundEvent.Id.RUNE_CORRUPTION_START,
				SoundEvent.Id.RUNE_CORRUPTION_BONUS,
				SoundEvent.Id.RUNE_CORRUPTION_OVERLOAD,
				SoundEvent.Id.RUNE_CORRUPTION_TRANSFORM,
				SoundEvent.Id.RUNE_CORRUPTION_NOTHING,
				SoundEvent.Id.RUNE_CORRUPTION_SHATTER,
				SoundEvent.Id.RUNE_DISMANTLED,
				SoundEvent.Id.CAST_FIZZLED,
				SoundEvent.Id.FROST_LANCE_SHATTER,
				SoundEvent.Id.EMBER_BEAM_IGNITE,
				SoundEvent.Id.EMBER_BEAM_WHITE_HOT,
				SoundEvent.Id.EMBER_SPIRITS_BURST,
				SoundEvent.Id.RUNE_MINE_BLAST,
				# PRD Zauber, Auslöser, Runenwörter 6.4, Etappe 15 (vorhandene Datei rune_lit.wav).
				SoundEvent.Id.RUNE_WORD_DISCOVERED,
				# Werkbank (PRD Item-Umschmieden 7, Etappe 4), vorhandene Dateien.
				SoundEvent.Id.REFORGE_REROLL,
				SoundEvent.Id.REFORGE_HIGH_TIER,
				SoundEvent.Id.REFORGE_SOCKET_ADDED,
				SoundEvent.Id.REFORGE_QUALITY_UP,
				SoundEvent.Id.REFORGE_QUALITY_DOWN,
				# Verderben von Ausrüstung (PRD Item-Umschmieden 6, Etappe 6), vorhandene Dateien.
				SoundEvent.Id.ITEM_CORRUPTION_START,
				SoundEvent.Id.ITEM_CORRUPTION_THIRD_AFFIX,
				SoundEvent.Id.ITEM_CORRUPTION_OVERLOAD,
				SoundEvent.Id.ITEM_CORRUPTION_UPHEAVAL,
				SoundEvent.Id.ITEM_CORRUPTION_NOTHING,
				SoundEvent.Id.ITEM_CORRUPTION_DECAY,
				# Boss-Ressourcen in der Werkbank (Item-Umbau Teil 3), vorhandene Dateien.
				SoundEvent.Id.REFORGE_AFTERGLOW,
				SoundEvent.Id.REFORGE_HOLD,
				SoundEvent.Id.REFORGE_TRANSFER,
				SoundEvent.Id.REFORGE_CHOICE_REVEAL,
				SoundEvent.Id.REFORGE_CHOICE_PICK,
				# Wegmarke (PRD Karten 10.1): vorläufig der Level-up-Ton, tiefer.
				SoundEvent.Id.WAYPOINT_OPENED,
			]
			as Array[SoundEvent.Id]
		)
	)
	var scenes_with_music: Array[AmbienceScene.Id] = []
	for ambience_def in config.ambiences:
		if ambience_def.stream == null:
			continue
		scenes_with_music.append(ambience_def.scene)
		assert_true(
			(ambience_def.stream as AudioStreamOggVorbis).loop,
			"%d läuft im Kreis" % ambience_def.scene
		)
	assert_eq(
		scenes_with_music,
		(
			[
				AmbienceScene.Id.DUNGEON,
				AmbienceScene.Id.BOSS_ARCHIVIST,
				AmbienceScene.Id.BOSS_ARCHIVIST_DARK,
			]
			as Array[AmbienceScene.Id]
		)
	)


func test_the_level_up_event_plays_on_the_sfx_bus() -> void:
	var config := load(AUDIO_CONFIG_PATH) as AudioConfig

	var level_up_bus: Variant = null
	for event_def in config.events:
		if event_def.event == SoundEvent.Id.LEVEL_UP:
			level_up_bus = event_def.bus

	assert_eq(level_up_bus, AudioBus.Id.SFX)


func test_every_event_has_an_entry_and_the_ui_events_use_the_ui_bus() -> void:
	var config := load(AUDIO_CONFIG_PATH) as AudioConfig

	var bus_by_event: Dictionary[SoundEvent.Id, AudioBus.Id] = {}
	for event_def in config.events:
		bus_by_event[event_def.event] = event_def.bus

	assert_eq(bus_by_event.size(), SoundEvent.Id.size())
	assert_eq(bus_by_event[SoundEvent.Id.UI_CONFIRM], AudioBus.Id.UI)
	assert_eq(bus_by_event[SoundEvent.Id.FIREBALL_CAST], AudioBus.Id.SFX)


func test_a_default_config_is_valid_and_has_the_suggested_defaults() -> void:
	var config := AudioConfig.new()

	assert_eq(config.validate(), [])
	assert_true(config.enabled)
	assert_eq(config.global_max_voices, 24)
	assert_eq(config.pool_size, 32)
	assert_eq(config.pause_ambience_volume_db, -8.0)
	var settings := config.create_default_settings()
	assert_almost_eq(settings.master, 0.8, 0.0001)
	assert_almost_eq(settings.ambience, 0.6, 0.0001)
	assert_almost_eq(settings.sfx, 0.8, 0.0001)
	assert_almost_eq(settings.ui, 0.7, 0.0001)


func test_an_event_without_a_file_is_not_an_error() -> void:
	var config := AudioConfig.new()
	config.events = [_build_event_def(SoundEvent.Id.BLINK)]

	assert_eq(config.validate(), [])


func test_a_duplicate_event_gives_one_message() -> void:
	var config := AudioConfig.new()
	config.events = [_build_event_def(SoundEvent.Id.BLINK), _build_event_def(SoundEvent.Id.BLINK)]

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "BLINK")


func test_a_pitch_min_above_pitch_max_gives_one_message() -> void:
	var event_def := _build_event_def(SoundEvent.Id.BLINK)
	event_def.pitch_min = 1.2
	event_def.pitch_max = 1.0

	var problems := event_def.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "pitch_min")


func test_a_pitch_of_zero_or_less_gives_one_message() -> void:
	var event_def := _build_event_def(SoundEvent.Id.BLINK)
	event_def.pitch_min = 0.0

	assert_eq(event_def.validate().size(), 1)


func test_zero_max_voices_gives_one_message() -> void:
	var event_def := _build_event_def(SoundEvent.Id.BLINK)
	event_def.max_voices = 0

	var problems := event_def.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "max_voices")


func test_negative_times_give_one_message_each() -> void:
	var event_def := _build_event_def(SoundEvent.Id.BLINK)
	event_def.min_interval_ms = -1
	event_def.max_length_ms = -1
	event_def.fade_out_ms = -1

	assert_eq(event_def.validate().size(), 3)


func test_an_empty_stream_entry_gives_one_message() -> void:
	var event_def := _build_event_def(SoundEvent.Id.BLINK)
	event_def.streams = [null]

	assert_eq(event_def.validate().size(), 1)


func test_a_default_volume_above_one_gives_one_message() -> void:
	var config := AudioConfig.new()
	config.default_sfx = 1.5

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "default_sfx")


func test_a_global_limit_above_the_pool_size_gives_one_message() -> void:
	var config := AudioConfig.new()
	config.global_max_voices = 40
	config.pool_size = 32

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "pool_size")


func test_a_duplicate_ambience_scene_gives_one_message() -> void:
	var config := AudioConfig.new()
	config.ambiences = [
		_build_ambience_def(AmbienceScene.Id.DUNGEON), _build_ambience_def(AmbienceScene.Id.DUNGEON)
	]

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "DUNGEON")


func test_an_ambience_for_the_scene_none_gives_one_message() -> void:
	var ambience_def := _build_ambience_def(AmbienceScene.Id.NONE)

	assert_eq(ambience_def.validate().size(), 1)


func test_negative_ambience_fades_give_one_message_each() -> void:
	var ambience_def := _build_ambience_def(AmbienceScene.Id.JEWELER)
	ambience_def.fade_in_ms = -5
	ambience_def.fade_out_ms = -5

	assert_eq(ambience_def.validate().size(), 2)


func test_problems_of_an_event_show_up_in_the_config() -> void:
	var config := AudioConfig.new()
	var event_def := _build_event_def(SoundEvent.Id.BLINK)
	event_def.max_voices = 0
	config.events = [event_def]

	assert_eq(config.validate().size(), 1)


func test_a_negative_ducking_fade_gives_one_message() -> void:
	var config := AudioConfig.new()
	config.pause_ducking_fade_ms = -1

	var problems := config.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "pause_ducking_fade_ms")
