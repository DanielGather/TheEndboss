extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13b): Die Talente der Runenmine sind im Kampf zu sehen.
# Springende Minen ziehen eine Spur, die kleinen Minen eines Rings (Glyphenkreis) sind verbunden
# und kleiner, ein bannender Ring (Glyphenbann) leuchtet, Zeitbomben zeigen ihre abbrennende
# Zündschnur, scharfe Minen mit Lockrune ihre Lockwellen. Ohne Bild der Talente (Boss-Kampf)
# bleibt alles wie bisher. Stumm geschaltet spielt die Ansicht keinen Ton.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const FRAME_MS: float = 16.0
const TOLERANCE: float = 0.001

var _config: RuneMineConfig
var _view: RuneMineView


func before_all() -> void:
	_config = load(CONFIG_PATH) as RuneMineConfig


func before_each() -> void:
	_view = RuneMineView.create(_config)
	add_child_autofree(_view)
	_view.set_process(false)


func after_each() -> void:
	AudioTestHelper.restore()


func _mine(at: Vector2, age_ms: float) -> RuneMine:
	var mine := RuneMine.create(at, 110.0, DamageRoll.create(1.0, false))
	mine.age_ms = age_ms
	mine.talent_state = RuneMineTalentState.new()
	return mine


func _show(mines: Array[RuneMine], picture: RuneMinePicture) -> void:
	_view.show_mines(FRAME_MS, mines, [] as Array[AreaPulse], picture)


func test_a_leaping_mine_draws_a_trail() -> void:
	var mine := _mine(Vector2.ZERO, 1000.0)
	mine.talent_state.leap_target_id = "a"
	var picture := RuneMinePicture.new()
	picture.form = RuneMineTalents.Form.LEAPING

	_show([mine] as Array[RuneMine], picture)
	mine.position = Vector2(10, 0)
	_show([mine] as Array[RuneMine], picture)

	assert_eq(_view.get_form_fx().get_trail_count(), 1)


func test_ring_mines_are_joined_and_a_banning_ring_glows() -> void:
	var mines: Array[RuneMine] = []
	for corner in 4:
		var mine := _mine(Vector2.from_angle(TAU * corner / 4.0) * 70.0, 1000.0)
		mine.group = RuneMineTalentState.GROUP_RING
		mine.talent_state.ring_id = 1
		mines.append(mine)
	var picture := RuneMinePicture.new()
	picture.form = RuneMineTalents.Form.GLYPH_RING
	picture.ban_centers = PackedVector2Array([Vector2.ZERO])
	picture.ban_radius_px = 70.0

	_show(mines, picture)

	assert_eq(_view.get_form_fx().get_ring_count(), 1)
	assert_eq(_view.get_form_fx().get_ban_count(), 1)


func test_a_time_bomb_burns_down_its_fuse() -> void:
	var mine := _mine(Vector2.ZERO, 750.0)
	var picture := RuneMinePicture.new()
	picture.form = RuneMineTalents.Form.TIME_BOMB
	picture.bomb_fuse_ms = 3000.0
	picture.has_tar = true

	_show([mine] as Array[RuneMine], picture)

	assert_eq(_view.get_form_fx().get_fuse_count(), 1)
	assert_almost_eq(_view.get_form_fx().get_fuse_share(mine), 0.25, TOLERANCE)


func test_only_armed_mines_lure() -> void:
	var picture := RuneMinePicture.new()
	picture.lure_radius_px = 140.0

	_show(
		[_mine(Vector2.ZERO, _config.arm_ms), _mine(Vector2(300, 0), 0.0)] as Array[RuneMine],
		picture
	)

	assert_eq(_view.get_form_fx().get_lure_count(), 1)


func test_without_picture_nothing_changes() -> void:
	var mine := _mine(Vector2.ZERO, 1000.0)
	mine.talent_state.leap_target_id = "a"

	_view.show_mines(FRAME_MS, [mine] as Array[RuneMine], [] as Array[AreaPulse])

	assert_eq(_view.get_form_fx().get_fuse_count(), 0)
	assert_eq(_view.get_form_fx().get_lure_count(), 0)
	assert_eq(_view.get_form_fx().get_ban_count(), 0)


func test_a_muted_view_is_silent() -> void:
	AudioTestHelper.install_probe(
		[SoundEvent.Id.RUNE_MINE_LAID, SoundEvent.Id.RUNE_MINE_BLAST] as Array[SoundEvent.Id]
	)
	_view.is_muted = true

	_view.show_mines(
		FRAME_MS,
		[_mine(Vector2.ZERO, 0.0)] as Array[RuneMine],
		[AreaPulse.create(Vector2.ZERO, 50.0, [] as Array[AbilityHit])] as Array[AreaPulse]
	)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_LAID), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_BLAST), 0)
