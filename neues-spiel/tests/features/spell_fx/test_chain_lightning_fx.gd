extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 7, Etappe 6): Der Kettenblitz ist sichtbar. Je Wurf ein Blitz aus
# einem Pool (höchstens `max_bolts`, wiederverwendet); die Glieder erscheinen um `link_delay_ms`
# versetzt; die Zacken werden in den ersten `jitter_ms` neu gewürfelt, danach steht die Form;
# ein erneuter Einschlag kommt von oben; ein Wurf ins Leere zuckt bis zum Zielpunkt (höchstens
# `arena_range_px`). Licht nur bei Krits; „Blitzen verringern“ dämpft Licht und Flackern und
# würfelt die Zacken seltener. Mit einer Wechsel-Rune die Farben des Elements. Je Wurf ein Ton für
# den Wurf und einer für Treffer oder Krit. Werte aus der echten Config.

const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const ELEMENTS_PATH: String = "res://src/config/combat/element_config.tres"
const FRAME_S: float = 0.016
## Obergrenze der Bilder, die ein Test wartet (Regel: Warteschleifen immer mit Obergrenze).
const MAX_FRAMES: int = 400

var _config: ChainLightningConfig
var _look: ChainLightningLook
var _elements: ElementConfig
var _fx: ChainLightningFx


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	_look = _config.look
	_elements = load(ELEMENTS_PATH) as ElementConfig
	_fx = ChainLightningFx.create(_config, _elements)
	add_child_autofree(_fx)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	AudioTestHelper.restore()


func _impacts(points: Array[Vector2], crit_index: int = -1) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	for index in points.size():
		var roll := DamageRoll.create(10.0, index == crit_index)
		impacts.append(SpellImpact.create(index, points[index], roll))
	return impacts


func _three_impacts(crit_index: int = -1) -> Array[SpellImpact]:
	return _impacts([Vector2(200, 0), Vector2(300, 50), Vector2(380, 0)], crit_index)


func _strike(impacts: Array[SpellImpact], element: Element.Kind = Element.Kind.LIGHTNING) -> void:
	_fx.show_strike(Vector2.ZERO, Vector2(200, 0), impacts, 0.0, element)


func _active_bolt() -> ChainLightningBolt:
	for bolt in _fx.get_bolts():
		if bolt.is_active():
			return bolt
	return null


func test_the_start_spell_fx_of_each_spell() -> void:
	var abilities := (
		(load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent).abilities
	)

	var chain := StartSpellFx.create_for(DungeonAbility.Id.CHAIN_LIGHTNING, abilities, _elements)
	var pulse := StartSpellFx.create_for(DungeonAbility.Id.PULSE, abilities, _elements)
	var fireball := StartSpellFx.create_for(DungeonAbility.Id.FIREBALL, abilities, _elements)

	assert_true(chain is ChainLightningFx)
	assert_true(pulse is PulseFx)
	assert_null(fireball, "der Feuerball hat seine eigene Szene")
	chain.free()
	pulse.free()


func test_a_strike_shows_one_bolt_through_all_impacts_from_the_origin() -> void:
	_strike(_three_impacts())

	var bolt := _active_bolt()
	assert_eq(_fx.get_active_count(), 1)
	assert_eq(bolt.get_link_count(), 3)
	assert_eq(bolt.get_link(0).from, Vector2.ZERO)
	assert_eq(bolt.get_link(0).to, Vector2(200, 0))
	assert_eq(bolt.get_link(1).from, Vector2(200, 0))
	assert_eq(bolt.get_link(2).to, Vector2(380, 0))
	assert_true(bolt.get_link(2).has_impact)


func test_the_links_appear_one_after_another() -> void:
	_strike(_three_impacts())
	var bolt := _active_bolt()

	assert_true(bolt.is_link_visible(0))
	assert_false(bolt.is_link_visible(1), "das zweite Glied erst nach link_delay_ms")
	bolt.advance(_look.link_delay_ms + 1.0)
	assert_true(bolt.is_link_visible(1))
	assert_false(bolt.is_link_visible(2))
	bolt.advance(_look.link_delay_ms)
	assert_true(bolt.is_link_visible(2))
	assert_eq(
		ChainLightningBolt.get_link_age_ms(100.0, 2, _look.link_delay_ms),
		100.0 - 2 * _look.link_delay_ms
	)


func test_a_link_fades_out_after_its_duration_and_the_bolt_ends() -> void:
	_strike(_three_impacts())
	var bolt := _active_bolt()

	bolt.advance(_look.link_duration_ms + 1.0)
	assert_false(bolt.is_link_visible(0))
	bolt.advance(bolt.get_total_ms())
	assert_false(bolt.is_active())
	assert_eq(_fx.get_active_count(), 0)


func test_a_jagged_line_keeps_its_ends_and_stays_within_the_amplitude() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var from := Vector2(10, 20)
	var to := Vector2(310, 20)

	var points := ChainLightningBolt.jag(from, to, _look, rng)

	assert_eq(points[0], from)
	assert_eq(points[points.size() - 1], to)
	assert_eq(points.size(), ceili(300.0 / _look.jag_spacing_px) + 1)
	for point in points:
		assert_true(absf(point.y - 20.0) <= _look.jag_amplitude_px + 0.001)


func test_the_jags_change_while_jittering_and_then_hold() -> void:
	_strike(_impacts([Vector2(400, 0)]))
	var bolt := _active_bolt()
	var first := bolt.get_link_points(0)

	bolt.advance(FRAME_S * 1000.0)
	var second := bolt.get_link_points(0)
	assert_ne(second, first, "neu gewürfelt im ersten Bild")
	bolt.advance(_look.jitter_ms)
	var settled := bolt.get_link_points(0)
	bolt.advance(FRAME_S * 1000.0)

	assert_eq(bolt.get_link_points(0), settled, "nach jitter_ms steht die Form")


func test_reduced_flashing_keeps_the_jags_and_dims_the_light() -> void:
	_strike(_impacts([Vector2(400, 0)], 0))
	var bright := _active_bolt()
	var bright_energy := bright.get_light_energy()
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))
	_strike(_impacts([Vector2(400, 0)], 0))
	var dimmed: ChainLightningBolt = null
	for bolt in _fx.get_bolts():
		if bolt != bright:
			dimmed = bolt
	var first := dimmed.get_link_points(0)

	dimmed.advance(FRAME_S * 1000.0)

	assert_eq(dimmed.get_link_points(0), first, "höchstens reduced_flicker_max_per_s neue Zacken")
	assert_almost_eq(
		dimmed.get_light_energy(), bright_energy * _elements.reduced_flash_factor, 0.05
	)


func test_only_a_crit_lights_up() -> void:
	_strike(_three_impacts())
	assert_false(_active_bolt().has_light())

	_strike(_three_impacts(1))

	assert_eq(_fx.get_lit_count(), 1)


func test_lights_are_capped() -> void:
	for index in _look.max_bolts:
		_strike(_three_impacts(0))

	assert_eq(_fx.get_lit_count(), _elements.max_highlight_lights)


func test_a_repeated_impact_strikes_from_above() -> void:
	var impacts := _impacts([Vector2(200, 0)])
	impacts.append(SpellImpact.create(0, Vector2(200, 0), DamageRoll.create(3.0, false), true))

	_strike(impacts)

	var repeat := _active_bolt().get_link(1)
	assert_eq(repeat.to, Vector2(200, 0))
	assert_almost_eq(repeat.from.y, -_look.strike_height_px, 0.001)
	assert_true(absf(repeat.from.x - 200.0) <= _look.strike_height_px * 0.15 + 0.001)


func test_a_strike_into_the_void_reaches_the_aim_point_at_most_the_arena_range() -> void:
	var none: Array[SpellImpact] = []
	_fx.show_strike(Vector2.ZERO, Vector2(300, 0), none, 0.0, Element.Kind.LIGHTNING)
	var near := _active_bolt()
	assert_eq(near.get_link_count(), 1)
	assert_eq(near.get_link(0).to, Vector2(300, 0))
	assert_false(near.get_link(0).has_impact, "ohne Funken und Nachleuchten")

	var far_aim := Vector2(_config.arena_range_px * 3.0, 0)
	_fx.show_strike(Vector2.ZERO, far_aim, none, 0.0, Element.Kind.LIGHTNING)

	var far_end := Vector2.ZERO
	for bolt in _fx.get_bolts():
		if bolt != near:
			far_end = bolt.get_link(0).to
	assert_almost_eq(far_end.x, _config.arena_range_px, 0.001)


func test_over_the_cap_new_bolts_are_dropped_and_finished_ones_are_reused() -> void:
	for index in _look.max_bolts + 3:
		_strike(_three_impacts())
	var node_count := _fx.get_child_count()

	assert_eq(_fx.get_active_count(), _look.max_bolts)
	for frame in MAX_FRAMES:
		if _fx.get_active_count() == 0:
			break
		_fx.advance(FRAME_S)
	assert_eq(_fx.get_active_count(), 0)
	_strike(_three_impacts())
	assert_eq(_fx.get_child_count(), node_count, "keine neuen Knoten")


func test_the_colors_are_its_own_or_those_of_a_switched_element() -> void:
	_strike(_three_impacts())
	var own := _active_bolt()
	assert_eq(own.get_halo_color(), _look.halo_color)
	assert_eq(own.get_core_color(), _look.core_color)

	_strike(_three_impacts(), Element.Kind.FROST)

	var frost_look := _elements.get_element(Element.Kind.FROST).look
	for bolt in _fx.get_bolts():
		if bolt != own:
			assert_eq(bolt.get_halo_color(), frost_look.condition_color)
			assert_eq(bolt.get_core_color(), frost_look.condition_highlight_color)


func test_the_afterglow_lies_on_the_ground_below_the_enemies_in_the_dungeon() -> void:
	_fx.put_ground_at(_look.dungeon_ground_z_index)

	assert_false(_fx.get_ground().z_as_relative)
	assert_eq(_fx.get_ground().z_index, _look.dungeon_ground_z_index)


func test_a_strike_plays_cast_and_hit_once_and_a_crit_instead_of_the_hit() -> void:
	(
		AudioTestHelper
		. install_probe(
			(
				[
					SoundEvent.Id.CHAIN_LIGHTNING_CAST,
					SoundEvent.Id.CHAIN_LIGHTNING_HIT,
					SoundEvent.Id.CHAIN_LIGHTNING_CRIT,
				]
				as Array[SoundEvent.Id]
			)
		)
	)

	_strike(_three_impacts())

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHAIN_LIGHTNING_CAST), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHAIN_LIGHTNING_HIT), 1, "nicht je Ziel")
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHAIN_LIGHTNING_CRIT), 0)
	AudioTestHelper.install_probe(
		(
			[SoundEvent.Id.CHAIN_LIGHTNING_HIT, SoundEvent.Id.CHAIN_LIGHTNING_CRIT]
			as Array[SoundEvent.Id]
		)
	)
	_strike(_three_impacts(2))
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHAIN_LIGHTNING_CRIT), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHAIN_LIGHTNING_HIT), 0)
