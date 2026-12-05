extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Die Glutgeister sind Flammengestalten, die
# um die Figur schweben. Kurz vor dem Angriffstakt nehmen sie Anlauf (`windup_ms` 160), beim Stoß
# stürzt sich ein Geist in `dash_ms` (90) auf sein Ziel und kehrt in `return_ms` (240) zurück.
# Erlöschen stiebt Funken, Neubildung sammelt sie; Opferglut zeigt einen Glutring mit Licht
# (höchstens
# `max_lights`). Funken höchstens `max_sparks`. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const CENTER: Vector2 = Vector2(500.0, 400.0)
const FRAME_MS: float = 16.0
const ATTACK_MS: float = 1200.0
## Obergrenze der Bilder, die ein Test wartet.
const MAX_FRAMES: int = 2000

var _config: EmberSpiritsConfig
var _look: EmberSpiritsLook
var _view: EmberSpiritsView
var _pack: EmberSpiritPack


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CONFIG_PATH) as EmberSpiritsConfig
	_look = _config.look
	_view = EmberSpiritsView.create(_config)
	add_child_autofree(_view)
	_pack = EmberSpiritPack.new()


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	AudioTestHelper.restore()


## Ein Bild: die Geister mit Ziel (`has_target`); Stöße gehen auf `strike_at`.
func _frame(
	strike_at: Vector2 = Vector2.INF, bursts: PackedVector2Array = PackedVector2Array()
) -> EmberSpiritPack.Step:
	var step := _pack.advance(
		FRAME_MS, 2, _config.lifetime_ms, _config.reform_ms, ATTACK_MS, strike_at != Vector2.INF
	)
	var strikes := PackedVector2Array()
	for _index in step.striking:
		strikes.append(strike_at)
	_view.show_spirits(FRAME_MS, CENTER, _pack, strikes, bursts)
	_view.advance(FRAME_MS / 1000.0)
	return step


func test_spirits_hover_around_the_figure() -> void:
	_frame()

	assert_eq(_view.get_visible_spirit_count(), 2)
	for index in 2:
		var distance := _view.get_spirit_position(index).distance_to(CENTER)
		assert_almost_eq(distance, _look.orbit_radius_px, _look.bob_px + 0.01)


func test_a_striking_spirit_dashes_to_its_target_and_comes_back() -> void:
	var target := CENTER + Vector2(250.0, 0.0)
	_frame(target)
	assert_true(_view.is_dashing(0), "der erste Takt stößt sofort")
	var start := _view.get_spirit_position(0).distance_to(target)

	for _frame_index in int(_look.dash_ms / FRAME_MS):
		_frame()
	assert_lt(_view.get_spirit_position(0).distance_to(target), start * 0.3, "am Ziel")

	for _frame_index in int(_look.return_ms / FRAME_MS) + 2:
		_frame()
	assert_false(_view.is_dashing(0))
	assert_almost_eq(
		_view.get_spirit_position(0).distance_to(CENTER),
		_look.orbit_radius_px,
		_look.windup_pull_px + _look.bob_px + 0.01
	)


func test_spirits_wind_up_just_before_their_attack() -> void:
	var target := CENTER + Vector2(250.0, 0.0)
	_frame(target)
	assert_eq(_view.get_windup_share(), 0.0, "gleich nach dem Stoß kein Anlauf")
	var frames := 0
	while _view.get_windup_share() == 0.0 and frames < MAX_FRAMES:
		_frame(target)
		frames += 1

	assert_gt(_view.get_windup_share(), 0.0)
	assert_lte(_pack.get_ms_until_attack(), _look.windup_ms, "erst im Fenster des Anlaufs")
	assert_gt(_pack.get_ms_until_attack(), 0.0)


func test_a_burned_out_spirit_scatters_sparks_and_a_new_one_gathers_them() -> void:
	_frame()
	var frames := 0
	while _view.get_visible_spirit_count() == 2 and frames < MAX_FRAMES:
		_frame()
		frames += 1
	assert_eq(_view.get_visible_spirit_count(), 1, "einer ist erloschen")
	assert_gt(_view.get_spark_count(), 0)

	frames = 0
	while _view.get_visible_spirit_count() < 2 and frames < MAX_FRAMES:
		_frame()
		frames += 1
	assert_eq(_view.get_visible_spirit_count(), 2, "neu gebildet")
	assert_gt(_view.get_spark_count(), 0, "aus Funken")


func test_a_burst_shows_a_ring_with_light_but_never_more_lights_than_allowed() -> void:
	var bursts := PackedVector2Array()
	for index in _look.max_lights + 2:
		bursts.append(CENTER + Vector2(index * 50.0, 0.0))

	_frame(Vector2.INF, bursts)

	assert_eq(_view.get_burst_count(), bursts.size())
	assert_eq(_view.get_lit_count(), _look.max_lights)
	assert_lte(_view.get_spark_count(), _look.max_sparks)
	for _frame_index in int(_look.burst_ms / FRAME_MS) + 2:
		_view.advance(FRAME_MS / 1000.0)
	assert_eq(_view.get_burst_count(), 0)
	assert_eq(_view.get_lit_count(), 0)


func test_a_strike_frame_sounds_once() -> void:
	AudioTestHelper.install_probe(
		(
			[SoundEvent.Id.EMBER_SPIRITS_STRIKE, SoundEvent.Id.EMBER_SPIRITS_BURST]
			as Array[SoundEvent.Id]
		)
	)

	_frame(CENTER + Vector2(100.0, 0.0), PackedVector2Array([CENTER]))

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_SPIRITS_STRIKE), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_SPIRITS_BURST), 1)
