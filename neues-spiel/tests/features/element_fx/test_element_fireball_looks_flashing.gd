extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Nachbesserung 7b): „Blitzen verringern“ dämpft auch das
# Flackern der Geschosse. Das Glühen flackert nur mit `reduced_flash_factor` seiner Stärke und
# höchstens `reduced_flicker_max_per_s`-mal je Sekunde; die Entladungen um den Kern des
# Blitz-Geschosses springen höchstens so oft neu. Ohne die Einstellung bleibt alles wie in der
# Config, und die Config selbst wird nie verändert. Werte aus der echten Config.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const ELEMENT_CONFIG_PATH: String = "res://src/config/combat/element_config.tres"
const TOLERANCE: float = 0.0001

var _element_config: ElementConfig
var _looks: ElementFireballLooks


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_element_config = load(ELEMENT_CONFIG_PATH) as ElementConfig
	var weapon := SCENE.instantiate() as DungeonFireball
	_looks = ElementFireballLooks.create(weapon.sprite_config, _element_config)
	weapon.free()


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _reduce_flashing() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))


func _configured_projectile(kind: Element.Kind) -> FireballEffectLookConfig:
	return _element_config.get_element(kind).look.projectile


func test_the_lightning_projectile_flickers_14_times_a_second_without_the_setting() -> void:
	var lightning := _looks.sprite_config_for(Element.Kind.LIGHTNING).effect_look

	assert_almost_eq(lightning.flicker_amount, 0.35, TOLERANCE)
	assert_almost_eq(lightning.flicker_per_s, 14.0, TOLERANCE)
	assert_almost_eq(
		_looks.look_for(Element.Kind.LIGHTNING).projectile_detail_speed, 18.0, TOLERANCE
	)


func test_reduced_flashing_damps_the_flicker_of_the_lightning_projectile() -> void:
	_reduce_flashing()

	var lightning := _looks.sprite_config_for(Element.Kind.LIGHTNING).effect_look

	# 0,35 × 0,25 = 0,0875; 14 je Sekunde gedeckelt auf 3.
	assert_almost_eq(
		lightning.flicker_amount, 0.35 * _element_config.reduced_flash_factor, TOLERANCE
	)
	assert_almost_eq(lightning.flicker_per_s, _element_config.reduced_flicker_max_per_s, TOLERANCE)
	assert_almost_eq(lightning.flicker_per_s, 3.0, TOLERANCE)


func test_reduced_flashing_slows_the_jumping_discharges() -> void:
	_reduce_flashing()

	var lightning := _looks.look_for(Element.Kind.LIGHTNING)

	assert_almost_eq(lightning.projectile_detail_speed, 3.0, TOLERANCE)
	assert_eq(lightning.projectile_detail, ElementLook.Detail.ARCS, "die Form bleibt")


func test_slow_flicker_keeps_its_pace_and_only_loses_strength() -> void:
	_reduce_flashing()

	var frost := _looks.sprite_config_for(Element.Kind.FROST).effect_look
	var frost_look := _looks.look_for(Element.Kind.FROST)

	# Frost: 0,04 × 0,25 = 0,01, 1,5 je Sekunde liegt unter der Grenze; die Kristalle drehen gleich.
	assert_almost_eq(frost.flicker_amount, 0.01, TOLERANCE)
	assert_almost_eq(frost.flicker_per_s, 1.5, TOLERANCE)
	assert_almost_eq(frost_look.projectile_detail_speed, 0.6, TOLERANCE)


func test_the_fireball_flickers_more_softly_too() -> void:
	var fire_flicker := _looks.get_sprite_config().effect_look.flicker_amount
	_reduce_flashing()

	var fire := _looks.sprite_config_for(Element.Kind.FIRE).effect_look

	assert_almost_eq(
		fire.flicker_amount, fire_flicker * _element_config.reduced_flash_factor, TOLERANCE
	)


func test_the_configs_stay_untouched_and_the_setting_can_be_switched_back() -> void:
	_reduce_flashing()
	_looks.sprite_config_for(Element.Kind.LIGHTNING)
	_looks.look_for(Element.Kind.LIGHTNING)
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(false))

	assert_almost_eq(_configured_projectile(Element.Kind.LIGHTNING).flicker_per_s, 14.0, TOLERANCE)
	assert_almost_eq(
		_element_config.get_element(Element.Kind.LIGHTNING).look.projectile_detail_speed,
		18.0,
		TOLERANCE
	)
	assert_same(
		_looks.sprite_config_for(Element.Kind.LIGHTNING).effect_look,
		_configured_projectile(Element.Kind.LIGHTNING)
	)
	assert_same(
		_looks.look_for(Element.Kind.LIGHTNING),
		_element_config.get_element(Element.Kind.LIGHTNING).look
	)
