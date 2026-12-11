extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.5): Das Bild der Sonnenkorona und der Feuerdrachen.
# Ein Takt der Korona zeigt je Getroffenem einen Strahl (höchstens `max_rays`), der in
# `ray_grow_share` von `ray_ms` bis zum Ziel wächst und nach `ray_ms` weg ist. Je Einschlag steigt
# ein Feuergeist auf (höchstens `max_drakes`), sein Glutring läuft in `ring_ms` bis an den Rand der
# Fläche, nach `drake_ms` zerstiebt er in Funken. Licht nur aus dem Vorrat; „Blitzen verringern“
# dämpft es. Werte aus dem Look der echten Sonnenkorona.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const ORIGIN: Vector2 = Vector2(500.0, 400.0)
const FRAME_S: float = 0.016

var _look: SpellFusionLook
var _view: SpellFusionView


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	var fusion := abilities.get_upgrade("beam_sun_corona").effect as SpellFusionEffect
	_look = fusion.get_look()
	_view = SpellFusionView.create(_look)
	add_child_autofree(_view)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _targets(count: int) -> PackedVector2Array:
	var targets := PackedVector2Array()
	for index in count:
		targets.append(ORIGIN + Vector2.from_angle(TAU * index / count) * 60.0)
	return targets


func _wait_ms(ms: float) -> void:
	var waited := 0.0
	while waited < ms:
		_view.advance(FRAME_S)
		waited += FRAME_S * 1000.0


func test_a_cloak_tick_shows_one_ray_per_target() -> void:
	_view.show_rays(ORIGIN, _targets(3), Element.Kind.FIRE)

	assert_eq(_view.get_ray_count(), 3)
	assert_eq(_view.get_ray_end(1), _targets(3)[1])
	assert_gt(_view.get_spark_count(), 0, "Funken am Ziel")


func test_no_targets_show_nothing() -> void:
	_view.show_rays(ORIGIN, PackedVector2Array(), Element.Kind.FIRE)

	assert_eq(_view.get_ray_count(), 0)
	assert_eq(_view.get_lit_lights().size(), 0)


func test_rays_are_capped() -> void:
	_view.show_rays(ORIGIN, _targets(_look.max_rays + 5), Element.Kind.FIRE)

	assert_eq(_view.get_ray_count(), _look.max_rays)


func test_a_ray_grows_to_its_target_and_fades_away() -> void:
	_view.show_rays(ORIGIN, _targets(1), Element.Kind.FIRE)
	assert_lt(_view.get_ray_reach(0), 1.0, "beginnt an der Figur")

	_wait_ms(_look.ray_ms * _look.ray_grow_share + 1.0)
	assert_almost_eq(_view.get_ray_reach(0), 1.0, 0.001)

	_wait_ms(_look.ray_ms)
	assert_eq(_view.get_ray_count(), 0)


func test_a_ray_is_shorter_than_a_cloak_tick() -> void:
	var cloak := (load(ABILITIES_PATH) as DungeonAbilitiesConfig).flame_cloak

	assert_lt(_look.ray_ms, cloak.base_tick_interval_ms)


func test_a_drake_rises_from_the_impact_and_its_ring_reaches_the_edge() -> void:
	var impacts: Array[Vector2] = [ORIGIN]
	_view.show_drakes(impacts, 90.0, Element.Kind.FIRE)
	assert_eq(_view.get_drake_count(), 1)

	_wait_ms(_look.ring_ms + 1.0)
	assert_almost_eq(_view.get_ring_radius(0), 90.0, 0.01)
	assert_lt(_view.get_drake_position(0).y, ORIGIN.y - _look.drake_rise_px * 0.5, "steigt auf")

	_wait_ms(_look.drake_ms)
	assert_eq(_view.get_drake_count(), 0)
	assert_gt(_view.get_spark_count(), 0, "zerstiebt in Funken")


func test_drakes_are_capped() -> void:
	var impacts: Array[Vector2] = []
	for index in _look.max_drakes + 3:
		impacts.append(ORIGIN + Vector2(index * 20.0, 0.0))
	_view.show_drakes(impacts, 90.0, Element.Kind.FIRE)

	assert_eq(_view.get_drake_count(), _look.max_drakes)


func test_lights_come_from_the_pool_and_go_out() -> void:
	var impacts: Array[Vector2] = []
	for index in _look.max_lights + 3:
		impacts.append(ORIGIN + Vector2(index * 20.0, 0.0))
	_view.show_drakes(impacts, 90.0, Element.Kind.FIRE)
	assert_eq(_view.get_lit_lights().size(), mini(_look.max_lights, _look.max_drakes))

	_wait_ms(maxf(_look.ray_ms, _look.drake_ms) + 20.0)
	assert_eq(_view.get_lit_lights().size(), 0)


func test_reduced_flashing_dims_the_light() -> void:
	_view.show_rays(ORIGIN, _targets(1), Element.Kind.FIRE)
	var full := _view.get_lit_lights()[0].energy
	var settings := InterfaceService.get_settings()
	settings.reduce_flashing = true
	InterfaceService.apply_settings(settings)

	var dimmed := SpellFusionView.create(_look)
	add_child_autofree(dimmed)
	dimmed.show_rays(ORIGIN, _targets(1), Element.Kind.FIRE)

	var lit := dimmed.get_lit_lights()
	assert_true(lit.is_empty() or lit[0].energy < full)


func test_the_view_is_found_again_under_its_parent() -> void:
	var parent := Node2D.new()
	add_child_autofree(parent)
	var fusion := SpellFusionEffect.new()

	var first := SpellFusionView.on(parent, fusion)

	assert_same(SpellFusionView.on(parent, fusion), first)
	assert_eq(parent.get_child_count(), 1)
