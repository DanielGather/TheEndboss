extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitt 13): die Töne des Archivars.

const BossScene = preload("res://src/features/boss_arena/archivist_boss.tscn")
const START: Vector2 = Vector2(912.0, 504.0)
const ARENA: Vector2 = Vector2(1824.0, 1008.0)

var _boss: ArchivistBoss
var _player: CircleHitbox = CircleHitbox.create(Vector2(100.0, 900.0), 18.0)


func before_each() -> void:
	var events: Array[SoundEvent.Id] = []
	for event: SoundEvent.Id in SoundEvent.Id.values():
		events.append(event)
	AudioTestHelper.install_probe(events)
	_boss = BossScene.instantiate() as ArchivistBoss
	add_child_autofree(_boss)
	_boss.rng = RandomNumberGenerator.new()
	_boss.rng.seed = 2
	_boss.begin(START)


func after_each() -> void:
	AudioTestHelper.restore()


func _steps(count: int) -> void:
	for step in count:
		_boss.advance(50.0, _player, ARENA)


func _voices(event: SoundEvent.Id) -> int:
	return AudioTestHelper.count_voices(event)


func _jump(section: ArchivistSection.Section) -> void:
	_boss.get_state().jump_to(section)
	_steps(1)


func test_every_lit_rune_sounds_higher_than_the_one_before() -> void:
	_boss.get_state().start_runes()
	_steps(39)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_RUNE_LIT), 0)
	_steps(90)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_RUNE_LIT), 4)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_RUNE_REVERSE), 0, "in Phase 1 nie")
	var pitches: Array[float] = []
	for voice_player in AudioService._voice_players:
		if voice_player.pitch_scale > 1.0:
			pitches.append(voice_player.pitch_scale)
	pitches.sort()
	assert_eq(pitches.size(), 3)
	assert_almost_eq(pitches[0], pow(2.0, 3.0 / 12.0), 0.001)
	assert_almost_eq(pitches[2], pow(2.0, 7.0 / 12.0), 0.001)


func test_waves_mirror_and_reflections_sound() -> void:
	_boss.get_state().start_runes()
	_steps(180)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_RUNE_WAVE), 1)
	_boss.get_state().start_mirror()
	_steps(1)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_MIRROR_UP), 1)
	_steps(21)
	_boss.register_fireball_hit(0)
	_steps(1)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_MIRROR_REFLECT), 1)


func test_seals_and_lanterns_sound_when_hit() -> void:
	_jump(ArchivistSection.Section.SEALS)
	_steps(80)
	var seal := ArchivistState.FIRST_SEAL_ID + _boss.get_state().get_seals().get_next_seal()
	for hit in 8:
		_boss.register_fireball_hit(seal)
	assert_gt(_voices(SoundEvent.Id.ARCHIVIST_SEAL_HIT), 0)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_SEAL_BROKEN), 1)
	_jump(ArchivistSection.Section.DARKNESS)
	_boss.register_fireball_hit(ArchivistState.FIRST_LANTERN_ID)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_LANTERN_LIT), 1)


func test_sign_strike_corridor_and_countdown_sound() -> void:
	_boss.get_state().start_sigil()
	_steps(22)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_SIGN_SHOWN), 1)
	_jump(ArchivistSection.Section.DECAY)
	_boss.get_state().start_strike()
	_steps(1)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_PLATE_CRACK), 1)
	_jump(ArchivistSection.Section.CORRIDOR)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_CORRIDOR_PATTERN), 1)
	_jump(ArchivistSection.Section.ENRAGE_TEST)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_ENRAGE_TICK), 1)
	_steps(20)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_ENRAGE_TICK), 2)


func test_the_exit_of_the_maze_sounds() -> void:
	_jump(ArchivistSection.Section.MAZE)
	var maze := _boss.get_state().get_maze()
	_boss.pull_player_relocation()
	_player.center = maze.get_cell_rect(maze.get_layout().exit).get_center()
	_steps(2)
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_MAZE_EXIT), 1)


func test_backwards_stands_over_the_grid_only() -> void:
	var announcements: Array[String] = []
	_boss.announced.connect(announcements.append)
	_boss.gameplay_config = _boss.gameplay_config.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	for phase in _boss.gameplay_config.rune_sequence.phases:
		phase.reverse_chance = 1.0
	_boss.begin(START)
	_boss.get_state().start_runes()
	_steps(45)
	assert_true(_boss.get_state().get_runes().is_reversed())
	assert_eq(_voices(SoundEvent.Id.ARCHIVIST_RUNE_REVERSE), 1)
	assert_has(announcements, _boss.ui_config.rune_announcement)
	assert_does_not_have(announcements, _boss.ui_config.reverse_announcement)


func test_the_last_phase_brings_the_dark_music() -> void:
	_jump(ArchivistSection.Section.DARKNESS)
	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.BOSS_ARCHIVIST_DARK)
	_jump(ArchivistSection.Section.DECAY)
	assert_eq(AudioService.get_current_ambience_scene(), AmbienceScene.Id.BOSS_ARCHIVIST)
