extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Die Höhepunkte (Flammenzunge, Zerspringen,
# Blitzeinschlag) kommen aus einem Pool mit Obergrenzen aus der `ElementConfig`: je Element
# höchstens `max_highlights_per_element` gleichzeitig (weitere fallen weg, es entstehen keine neuen
# Knoten), Lichter höchstens `max_highlight_lights`, über `particle_enemy_limit` Gegnern keine
# Partikel. „Blitzen verringern“ dämpft Lichtblitz und Licht auf `reduced_flash_factor`.

const CONFIG_PATH: String = "res://src/config/combat/element_config.tres"
## Obergrenze der Wartezeit (Regel: Warteschleifen immer mit Obergrenze): so oft 0,05 s.
const MAX_WAIT_STEPS: int = 60

var _config: ElementConfig
var _pool: ElementHighlightPool


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CONFIG_PATH) as ElementConfig
	_pool = ElementHighlightPool.create(_config)
	add_child_autofree(_pool)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func test_every_element_plays_its_highlight() -> void:
	for kind: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		assert_not_null(_pool.play(kind, Vector2.ZERO, Vector2(40.0, 0.0)))
		assert_eq(_pool.get_active_count(kind), 1)


func test_over_the_cap_new_highlights_are_dropped_without_new_nodes() -> void:
	var cap := _config.max_highlights_per_element
	for index in cap:
		_pool.play(Element.Kind.FROST, Vector2.ZERO, Vector2.ZERO)
	var node_count := _pool.get_child_count()

	assert_null(_pool.play(Element.Kind.FROST, Vector2.ZERO, Vector2.ZERO))
	assert_eq(_pool.get_active_count(Element.Kind.FROST), cap)
	assert_eq(_pool.get_child_count(), node_count)


func test_a_finished_highlight_is_reused() -> void:
	var first := _pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO)
	for wait_step in MAX_WAIT_STEPS:
		if not first.is_active():
			break
		await wait_seconds(0.05)
	assert_false(first.is_active(), "endet nach seiner Dauer")

	var second := _pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO)

	assert_same(second, first)


func test_lights_are_capped_over_all_elements() -> void:
	for index in _config.max_highlights_per_element:
		_pool.play(Element.Kind.FROST, Vector2.ZERO, Vector2.ZERO)
		_pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO)

	assert_eq(_pool.get_lit_count(), _config.max_highlight_lights)


func test_the_flame_tongue_has_no_light() -> void:
	var tongue := _pool.play(Element.Kind.FIRE, Vector2.ZERO, Vector2(50.0, 0.0))

	assert_false(tongue.has_light())
	assert_eq(_pool.get_lit_count(), 0)


func test_a_big_crowd_drops_the_particles_but_keeps_the_shape() -> void:
	_pool.set_crowd_size(_config.particle_enemy_limit + 1)

	var strike := _pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO)

	assert_false(strike.has_particles())
	assert_true(strike.is_active())
	_pool.set_crowd_size(0)
	assert_true(_pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO).has_particles())


func test_reduced_flashing_dims_flash_and_light() -> void:
	var bright := _pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO)
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))

	var dimmed := _pool.play(Element.Kind.LIGHTNING, Vector2.ZERO, Vector2.ZERO)

	assert_almost_eq(dimmed.get_flash_factor(), _config.reduced_flash_factor, 0.0001)
	assert_almost_eq(bright.get_flash_factor(), 1.0, 0.0001)
	assert_lt(dimmed.get_light_energy(), bright.get_light_energy())
