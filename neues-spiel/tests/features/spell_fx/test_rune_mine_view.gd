extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Die Runenmine ist ein Runenzeichen am
# Boden: vergrößert (`unarmed_scale` 1,35), bis sie scharf ist, dann rastet es mit einem
# Aufblitzen in `lock_ms` (180) auf Größe 1 ein. Im Boss-Kampf blinkt es `warn_ms` (700) vor dem
# Ende
# der Zündschnur. Eine Explosion zeigt Ring, Glut, Licht und einen Bodenriss, der nach `crack_ms`
# (1400) weg ist; zünden zwei Minen im selben Bild, läuft eine Zündschnur zwischen ihnen. Werte aus
# der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const FRAME_MS: float = 16.0

var _config: RuneMineConfig
var _look: RuneMineLook


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CONFIG_PATH) as RuneMineConfig
	_look = _config.look


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	AudioTestHelper.restore()


func _view(fuse_ms: float = 0.0) -> RuneMineView:
	var view := RuneMineView.create(_config, fuse_ms)
	add_child_autofree(view)
	return view


func _mine_aged(age_ms: float, at: Vector2 = Vector2.ZERO) -> RuneMine:
	var mine := RuneMine.create(at, _config.explosion_radius_px, DamageRoll.create(1.0, false))
	mine.age_ms = age_ms
	return mine


func _blast(at: Vector2) -> AreaPulse:
	return AreaPulse.create(at, _config.explosion_radius_px, [] as Array[AbilityHit])


func test_the_glyph_is_enlarged_until_armed_and_locks_in_with_a_flash() -> void:
	var view := _view()

	assert_eq(view.get_glyph_scale(_mine_aged(0.0)), _look.unarmed_scale)
	assert_eq(view.get_lock_flash(_mine_aged(_config.arm_ms - 1.0)), 0.0)
	assert_gt(view.get_lock_flash(_mine_aged(_config.arm_ms)), 0.0, "Aufblitzen beim Einrasten")
	assert_almost_eq(view.get_glyph_scale(_mine_aged(_config.arm_ms + _look.lock_ms)), 1.0, 0.0001)
	assert_eq(view.get_lock_flash(_mine_aged(_config.arm_ms + _look.lock_ms)), 0.0)


func test_only_in_the_boss_fight_a_mine_warns_before_its_fuse_ends() -> void:
	var fuse := _config.arena_fuse_ms
	var dungeon := _view()
	var arena := _view(fuse)

	assert_false(dungeon.is_warning(_mine_aged(fuse - 10.0)))
	assert_false(arena.is_warning(_mine_aged(fuse - _look.warn_ms - 10.0)))
	assert_true(arena.is_warning(_mine_aged(fuse - _look.warn_ms + 10.0)))


func test_an_explosion_shows_a_blast_with_light_and_a_crack_that_fades() -> void:
	var view := _view()
	var mines: Array[RuneMine] = []

	view.show_mines(FRAME_MS, mines, [_blast(Vector2(100, 100))] as Array[AreaPulse])

	assert_eq(view.get_blast_count(), 1)
	assert_eq(view.get_crack_count(), 1)
	assert_eq(view.get_lit_count(), 1)
	assert_gt(view.get_spark_count(), 0)
	view.advance(_look.explosion_ms / 1000.0)
	assert_eq(view.get_blast_count(), 0)
	assert_eq(view.get_lit_count(), 0)
	assert_eq(view.get_crack_count(), 1, "der Riss bleibt länger")
	view.advance(_look.crack_ms / 1000.0)
	assert_eq(view.get_crack_count(), 0)


func test_a_chain_links_the_mines_that_go_off_together() -> void:
	var view := _view()
	var blasts: Array[AreaPulse] = [
		_blast(Vector2.ZERO), _blast(Vector2(150, 0)), _blast(Vector2(300, 0))
	]

	view.show_mines(FRAME_MS, [] as Array[RuneMine], blasts)

	assert_eq(view.get_link_count(), 2)
	assert_lte(view.get_lit_count(), _look.max_lights)
	view.advance(_look.chain_ms / 1000.0)
	assert_eq(view.get_link_count(), 0)


func test_blasts_and_cracks_keep_to_their_limits() -> void:
	var view := _view()
	var blasts: Array[AreaPulse] = []
	for index in _look.max_cracks + 3:
		blasts.append(_blast(Vector2(index * 40.0, 0.0)))

	view.show_mines(FRAME_MS, [] as Array[RuneMine], blasts)

	assert_eq(view.get_blast_count(), _look.max_blasts)
	assert_eq(view.get_crack_count(), _look.max_cracks)
	assert_eq(view.get_lit_count(), _look.max_lights)


func test_laying_arming_and_blasting_each_sound_once_per_frame() -> void:
	AudioTestHelper.install_probe(
		(
			[
				SoundEvent.Id.RUNE_MINE_LAID,
				SoundEvent.Id.RUNE_MINE_ARMED,
				SoundEvent.Id.RUNE_MINE_BLAST
			]
			as Array[SoundEvent.Id]
		)
	)
	var view := _view()
	var mine := _mine_aged(0.0)
	view.show_mines(FRAME_MS, [mine] as Array[RuneMine], [] as Array[AreaPulse])
	mine.age_ms = _config.arm_ms
	view.show_mines(FRAME_MS, [mine] as Array[RuneMine], [] as Array[AreaPulse])
	mine.age_ms += FRAME_MS
	view.show_mines(
		FRAME_MS,
		[mine] as Array[RuneMine],
		[_blast(Vector2.ZERO), _blast(Vector2.ONE)] as Array[AreaPulse]
	)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_LAID), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_ARMED), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_BLAST), 1)
