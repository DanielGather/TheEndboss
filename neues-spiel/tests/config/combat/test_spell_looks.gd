extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 7, Etappe 6): Die Optik von Kettenblitz und Pulsschlag steht in
# eigenen Look-Resources an ihren Configs (Regel 8). Die echten .tres laden mit Look und sind
# gültig; ungültige Werte erzeugen je eine Meldung, auch über die Config des Zaubers.

const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"


func test_the_chain_lightning_config_has_a_valid_look() -> void:
	var config := load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig

	assert_not_null(config.look)
	assert_eq(config.look.validate(), [] as Array[String])
	assert_eq(config.validate(), [] as Array[String])


func test_the_pulse_config_has_a_valid_look() -> void:
	var config := load(PULSE_PATH) as PulseConfig

	assert_not_null(config.look)
	assert_eq(config.look.validate(), [] as Array[String])
	assert_eq(config.validate(), [] as Array[String])


func test_the_default_looks_are_valid() -> void:
	assert_eq(ChainLightningLook.new().validate(), [] as Array[String])
	assert_eq(PulseLook.new().validate(), [] as Array[String])


func test_a_broken_chain_lightning_look_is_reported() -> void:
	var look := ChainLightningLook.new()
	look.halo_width_px = 0.0
	look.core_width_share = 1.5
	look.flicker_amount = -0.1
	look.link_delay_ms = -1.0
	look.spark_count = -1
	look.max_bolts = 0

	assert_eq(look.validate().size(), 6)


func test_a_broken_pulse_look_is_reported() -> void:
	var look := PulseLook.new()
	look.expand_ms = 0.0
	look.ring_alpha = 0.0
	look.distortion_px = -1.0
	look.ember_count = -1
	look.max_waves = 0

	assert_eq(look.validate().size(), 5)


func test_the_spell_configs_pass_on_the_problems_of_their_look() -> void:
	var chain := load(CHAIN_LIGHTNING_PATH).duplicate(true) as ChainLightningConfig
	chain.look.max_bolts = 0
	var pulse := load(PULSE_PATH).duplicate(true) as PulseConfig
	pulse.look.max_waves = 0

	assert_eq(chain.validate().size(), 1)
	assert_string_starts_with(chain.validate()[0], "look: ")
	assert_eq(pulse.validate().size(), 1)
	assert_string_starts_with(pulse.validate()[0], "look: ")
