extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.2 und 4.5, Etappe 2): Takt, Würfe und Aufheizen des
# Glutstrahls. Werte aus der echten Config: Takt 150 ms, +10 % je 0,5 s auf demselben Ziel,
# höchstens +100 %; ein Wurf ist jede volle Sekunde.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const FRAME_MS: float = 16.0

var _config: EmberBeamConfig
var _channel: EmberBeamChannel


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberBeamConfig


func before_each() -> void:
	_channel = EmberBeamChannel.create(_config)


## Lässt den Strahl `duration_ms` lang in Bildern von 16 ms auf `target` brennen; gibt die Summe
## der Takte und Würfe zurück ([Takte, Würfe]).
func _burn(
	duration_ms: float, target: String, tick_ms: float, heat_rate: float = 1.0
) -> Array[int]:
	var ticks := 0
	var casts := 0
	var elapsed := 0.0
	while elapsed < duration_ms - 0.001:
		var step := _channel.advance(FRAME_MS, target, tick_ms, heat_rate)
		ticks += step.tick_count
		casts += step.started_casts
		elapsed += FRAME_MS
	return [ticks, casts] as Array[int]


func test_the_first_tick_and_the_first_cast_come_at_once() -> void:
	var step := _channel.advance(FRAME_MS, "a", _config.base_cooldown_ms, 1.0)

	assert_eq(step.tick_count, 1)
	assert_eq(step.started_casts, 1)
	assert_true(_channel.is_burning())


func test_the_tick_keeps_its_rhythm_over_frames_that_do_not_fit() -> void:
	# 3 s in Bildern von 16 ms: der erste Takt sofort, dann alle 150 ms (Restzeit läuft weiter).
	var counts := _burn(3008.0, "a", _config.base_cooldown_ms)

	assert_eq(counts[0], 1 + int(floor((3008.0 - FRAME_MS) / _config.base_cooldown_ms)))


func test_cooldown_reduction_shortens_the_tick() -> void:
	# Mit 20 % Abklingzeitverringerung dauert ein Takt 120 ms: mehr Takte in derselben Zeit.
	var reduced_ms := Cooldown.calculate_cooldown_ms(_config.base_cooldown_ms / 1000.0, 0.2)
	assert_almost_eq(reduced_ms, 120.0, 0.001)
	var normal := _burn(3008.0, "a", _config.base_cooldown_ms)[0]
	_channel.stop()

	var faster := _burn(3008.0, "a", reduced_ms)[0]

	assert_eq(faster, 1 + int(floor((3008.0 - FRAME_MS) / reduced_ms)))
	assert_gt(faster, normal)


func test_a_cast_is_every_full_second() -> void:
	# Beim Anbrennen ein Wurf, danach je volle Sekunde einer: 3,5 s = 4 Würfe.
	assert_eq(_burn(3504.0, "a", _config.base_cooldown_ms)[1], 4)


func test_the_beam_heats_up_in_steps_on_the_same_target() -> void:
	_channel.advance(FRAME_MS, "a", _config.base_cooldown_ms, 1.0)
	assert_eq(_channel.get_heat_bonus(), 0.0, "beginnt bei 0")

	_burn(496.0, "a", _config.base_cooldown_ms)
	assert_almost_eq(_channel.get_heat_bonus(), 0.0, 0.0001, "496 ms: noch keine Stufe")
	_burn(16.0, "a", _config.base_cooldown_ms)
	assert_almost_eq(_channel.get_heat_bonus(), 0.1, 0.0001, "nach 0,5 s +10 %")
	_burn(1008.0, "a", _config.base_cooldown_ms)
	assert_almost_eq(_channel.get_heat_bonus(), 0.3, 0.0001, "nach 1,5 s +30 %")


func test_the_heat_stops_at_the_maximum() -> void:
	_burn(20000.0, "a", _config.base_cooldown_ms)

	assert_almost_eq(_channel.get_heat_bonus(), _config.heat_max_percent / 100.0, 0.0001)
	assert_almost_eq(_channel.get_heat_fraction(), 1.0, 0.0001)


func test_a_new_target_starts_at_zero_but_the_tick_goes_on() -> void:
	_burn(1504.0, "a", _config.base_cooldown_ms)
	assert_gt(_channel.get_heat_bonus(), 0.0)

	var step := _channel.advance(FRAME_MS, "b", _config.base_cooldown_ms, 1.0)

	assert_eq(_channel.get_heat_bonus(), 0.0)
	assert_eq(step.started_casts, 0, "der Wurf läuft weiter")
	assert_eq(_channel.get_target_key(), "b")


func test_going_out_resets_everything() -> void:
	_burn(2000.0, "a", _config.base_cooldown_ms)

	var step := _channel.advance(FRAME_MS, "", _config.base_cooldown_ms, 1.0)

	assert_eq(step.tick_count, 0)
	assert_false(_channel.is_burning())
	assert_eq(_channel.get_heat_bonus(), 0.0)
	var again := _channel.advance(FRAME_MS, "a", _config.base_cooldown_ms, 1.0)
	assert_eq(again.tick_count, 1, "neu angebrannt: sofort ein Takt")
	assert_eq(again.started_casts, 1)


func test_a_faster_heat_rate_reaches_the_steps_sooner() -> void:
	# Bündelung Stufe 1: 30 % schneller, also nach 1008 ms Brennzeit 1,3 s Hitze = 2 Stufen.
	_channel.advance(FRAME_MS, "a", _config.base_cooldown_ms, 1.3)
	_burn(1008.0, "a", _config.base_cooldown_ms, 1.3)

	assert_almost_eq(_channel.get_heat_bonus(), 0.2, 0.0001)
