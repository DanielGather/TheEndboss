extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Der Glutstrahl ist ein Strahl mit
# fließender Glut, der mit dem Aufheizen von Orange zu Weiß wird und breiter wird
# (`heat_widen_share`
# 1: doppelt so breit), mit dünneren Nebenstrahlen (Streulicht), Lichtern entlang des Strahls
# (`light_count` 3, Stärke mit der Hitze, „Blitzen verringern“ dämpft) und Funken am Ziel (höchstens
# `max_sparks`). Töne beim Anbrennen und bei voller Hitze. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const ORIGIN: Vector2 = Vector2(0.0, 0.0)
const TARGET: Vector2 = Vector2(300.0, 0.0)
## Obergrenze der Bilder, die ein Test wartet.
const MAX_FRAMES: int = 300

var _config: EmberBeamConfig
var _look: EmberBeamLook
var _view: EmberBeamView


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CONFIG_PATH) as EmberBeamConfig
	_look = _config.look
	_view = EmberBeamView.create(_config)
	add_child_autofree(_view)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	AudioTestHelper.restore()


func _ends(points: Array[Vector2]) -> PackedVector2Array:
	return PackedVector2Array(points)


func test_the_hot_beam_is_wider_and_whiter_than_the_cold_one() -> void:
	_view.show_beam(ORIGIN, _ends([TARGET]), 0.0)
	var cold_width := _view.get_core_width()
	assert_eq(_view.get_beam_color(), _look.cold_color)

	_view.show_beam(ORIGIN, _ends([TARGET]), 1.0)

	assert_almost_eq(cold_width, _look.core_width_px, 0.0001)
	assert_almost_eq(
		_view.get_core_width(), _look.core_width_px * (1.0 + _look.heat_widen_share), 0.0001
	)
	assert_eq(_view.get_beam_color(), _look.hot_color)


func test_split_beams_are_shown_for_each_side_target_and_vanish_with_the_beam() -> void:
	_view.show_beam(ORIGIN, _ends([TARGET, Vector2(350, 50), Vector2(320, -60)]), 0.5)
	assert_eq(_view.get_split_count(), 2)

	_view.show_beam(ORIGIN, PackedVector2Array(), 0.0)

	assert_false(_view.is_showing())
	assert_eq(_view.get_split_count(), 0)
	assert_eq(_view.get_lit_lights().size(), 0, "ohne Strahl kein Licht")


func test_lights_lie_on_the_beam_and_grow_with_the_heat() -> void:
	_view.show_beam(ORIGIN, _ends([TARGET]), 0.0)
	var lights := _view.get_lit_lights()
	assert_eq(lights.size(), _look.light_count)
	assert_almost_eq(lights[0].energy, _look.light_energy * 0.5, 0.0001)
	for light in lights:
		assert_almost_eq(light.position.y, 0.0, 0.0001)
		assert_between(light.position.x, ORIGIN.x, TARGET.x)

	_view.show_beam(ORIGIN, _ends([TARGET]), 1.0)

	assert_almost_eq(_view.get_lit_lights()[0].energy, _look.light_energy, 0.0001)


func test_reduced_flashing_dims_the_lights() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))
	var factor := GameState.game_content.element_config.reduced_flash_factor

	_view.show_beam(ORIGIN, _ends([TARGET]), 1.0)

	assert_almost_eq(_view.get_lit_lights()[0].energy, _look.light_energy * factor, 0.0001)


func test_sparks_spray_at_the_target_but_never_beyond_their_limit() -> void:
	_view.show_beam(ORIGIN, _ends([TARGET]), 1.0)

	for _frame in MAX_FRAMES:
		_view.advance(0.016)

	assert_gt(_view.get_spark_count(), 0)
	assert_lte(_view.get_spark_count(), _look.max_sparks)


func test_igniting_and_reaching_white_heat_each_sound_once() -> void:
	AudioTestHelper.install_probe(
		(
			[SoundEvent.Id.EMBER_BEAM_IGNITE, SoundEvent.Id.EMBER_BEAM_WHITE_HOT]
			as Array[SoundEvent.Id]
		)
	)

	_view.show_beam(ORIGIN, _ends([TARGET]), 0.0)
	_view.show_beam(ORIGIN, _ends([TARGET]), 0.5)
	_view.show_beam(ORIGIN, _ends([TARGET]), 1.0)
	_view.show_beam(ORIGIN, _ends([TARGET]), 1.0)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_BEAM_IGNITE), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_BEAM_WHITE_HOT), 1)
