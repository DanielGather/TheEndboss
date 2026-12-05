extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.5, Etappe 12): Ein ausgelöster Zauber ist zu erkennen:
# Ein Lichtfaden läuft vom Auslöser (Krit-Treffer, Leiche, Blink-Startpunkt, Figur) zur Stabspitze,
# in der Akzentfarbe des gebundenen Zaubers, und lässt sie aufleuchten. Widerhall (Echo-Ringe),
# Todesfunke (Nova bis zu ihrem Umkreis) und Überladung (Entladung an der Stabspitze) haben eigene
# Effekte in der Farbe ihrer Rune. Höchstens `max_effects` gleichzeitig. Werte aus der echten
# Config.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"

var _catalog: RuneCatalog
var _look: TriggerFxLook
var _player: PlayerCharacter


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_catalog = load(CATALOG_PATH) as RuneCatalog
	_look = _catalog.trigger_look
	_player = add_child_autofree(
		(load("res://src/features/player/player_character.tscn") as PackedScene).instantiate()
	)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _fx(spell_id: DungeonAbility.Id = DungeonAbility.Id.FROST_LANCE) -> TriggerFxView:
	var fx := TriggerFxView.create(_catalog, _player, spell_id)
	add_child_autofree(fx)
	return fx


func _accent_of(spell_id: DungeonAbility.Id) -> Color:
	for skill_rune in _catalog.skill_runes:
		if skill_rune.ability_id == spell_id:
			return skill_rune.accent_color
	return Color.WHITE


func _duration_s(fx: TriggerFxView, kind: TriggerFxView.Kind) -> float:
	return fx.get_duration_ms(kind) / 1000.0 + 0.01


func test_a_trigger_draws_a_thread_from_the_source_to_the_staff_in_the_spell_color() -> void:
	var fx := _fx(DungeonAbility.Id.FROST_LANCE)

	fx.show_trigger(Vector2(400, 300))

	assert_eq(fx.count_of(TriggerFxView.Kind.THREAD), 1)
	assert_eq(fx.get_thread_color(), _accent_of(DungeonAbility.Id.FROST_LANCE))
	assert_eq(fx.get_effect_start(0), Vector2(400, 300))
	assert_eq(fx.get_effect_end(0), _player.get_muzzle_position(), "zur Stabspitze")


func test_the_thread_ends_after_its_time() -> void:
	var fx := _fx()
	fx.show_trigger(Vector2(400, 300))

	assert_almost_eq(
		fx.get_duration_ms(TriggerFxView.Kind.THREAD),
		_look.thread_travel_ms + _look.thread_linger_ms + _look.flare_ms,
		0.0001,
		"Laufen, Stehen, dann das Aufleuchten am Stab"
	)
	fx.advance(_duration_s(fx, TriggerFxView.Kind.THREAD) - 0.02)
	assert_eq(fx.get_active_count(), 1)
	fx.advance(0.03)

	assert_eq(fx.get_active_count(), 0)


func test_reverb_nova_and_overcharge_have_their_own_effects_in_their_rune_color() -> void:
	var fx := _fx()

	fx.show_reverb(Vector2(10, 20))
	fx.show_nova(Vector2(30, 40), 80.0)
	fx.show_overcharge()

	assert_eq(fx.count_of(TriggerFxView.Kind.REVERB), 1)
	assert_eq(fx.count_of(TriggerFxView.Kind.NOVA), 1)
	assert_eq(fx.count_of(TriggerFxView.Kind.OVERCHARGE), 1)
	assert_eq(fx.get_effect_radius(1), 80.0, "die Nova reicht bis an ihren Umkreis")
	assert_eq(fx.get_effect_color(0), _catalog.get_support_rune(&"reverb").accent_color)
	assert_eq(fx.get_effect_color(1), _catalog.get_support_rune(&"death_spark").accent_color)
	assert_eq(fx.get_effect_color(2), _catalog.get_support_rune(&"overcharge").accent_color)


func test_at_most_max_effects_run_at_once() -> void:
	var fx := _fx()
	for index in _look.max_effects + 10:
		fx.show_nova(Vector2(index, 0), 80.0)

	assert_eq(fx.get_active_count(), _look.max_effects)


func test_reduced_flashing_dims_the_light() -> void:
	var fx := _fx()
	fx.show_nova(Vector2.ZERO, 80.0)
	var normal := fx.get_light_energy()
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))
	var reduced_fx := _fx()
	reduced_fx.show_nova(Vector2.ZERO, 80.0)

	assert_gt(normal, 0.0)
	assert_lt(reduced_fx.get_light_energy(), normal)
