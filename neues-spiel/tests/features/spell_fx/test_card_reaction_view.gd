extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 8.1 und 8.2): Das Bild von Splittertod und
# Thermoschock. Beim Splittertod fliegt je Ziel eine Scherbe vom Toten zum Getroffenen, kommt nach
# `shard_flight_ms` an und zerstiebt dort in Funken; nach dem Bersten ist er weg. Beim Thermoschock
# läuft die Feuerwalze in `blast_ring_ms` bis an den Rand der Fläche, nach `blast_ms` ist er weg.
# Höchstens `max_shatter_deaths` bzw. `max_thermal_shocks` zugleich, Licht nur aus dem Vorrat,
# „Blitzen verringern“ dämpft es. Im Dungeon zeigt `DungeonEnemies` die Reaktionen, die
# `CardElementEffects` ausgelöst hat. Werte aus dem echten Look.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const ENEMIES_SCENE_PATH: String = "res://src/features/dungeon/enemies/dungeon_enemies.tscn"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ORIGIN: Vector2 = Vector2(500.0, 400.0)
const FRAME_S: float = 0.016

var _look: CardReactionLook
var _view: CardReactionView


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_look = (load(ABILITIES_PATH) as DungeonAbilitiesConfig).card_reaction_look
	_view = CardReactionView.create(_look)
	add_child_autofree(_view)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _targets(count: int) -> PackedVector2Array:
	var targets := PackedVector2Array()
	for index in count:
		targets.append(ORIGIN + Vector2.from_angle(TAU * index / count) * 100.0)
	return targets


func _wait_ms(ms: float) -> void:
	var waited := 0.0
	while waited < ms:
		_view.advance(FRAME_S)
		waited += FRAME_S * 1000.0


func test_a_shatter_death_sends_one_shard_to_each_target() -> void:
	var targets := _targets(3)
	_view.show_shatter_death(ORIGIN, targets)

	assert_eq(_view.get_shatter_death_count(), 1)
	assert_eq(_view.get_shard_position(0, 1), ORIGIN, "die Scherben starten am Toten")
	_wait_ms(_look.shard_flight_ms * 0.5)
	var halfway := _view.get_shard_position(0, 1)
	assert_gt(halfway.distance_to(ORIGIN), 0.0)
	assert_lt(halfway.distance_to(targets[1]), ORIGIN.distance_to(targets[1]))


func test_shards_burst_into_sparks_on_arrival_and_the_death_ends() -> void:
	_view.show_shatter_death(ORIGIN, _targets(3))
	_wait_ms(_look.shard_flight_ms - 40.0)
	var before := _view.get_spark_count()

	_wait_ms(60.0)

	assert_gt(_view.get_spark_count(), before, "Reif-Funken an den Zielen")
	_wait_ms(maxf(_look.burst_ms, _look.shard_flight_ms))
	assert_eq(_view.get_shatter_death_count(), 0)


func test_a_shatter_death_without_targets_still_bursts() -> void:
	_view.show_shatter_death(ORIGIN, PackedVector2Array())

	assert_eq(_view.get_shatter_death_count(), 1)
	assert_gt(_view.get_spark_count(), 0)


func test_the_fire_ring_reaches_the_edge_of_the_area() -> void:
	_view.show_thermal_shock(ORIGIN, 90.0)

	assert_eq(_view.get_thermal_shock_count(), 1)
	assert_eq(_view.get_blast_ring_radius(0), 0.0)
	_wait_ms(_look.blast_ring_ms * 0.5)
	assert_between(_view.get_blast_ring_radius(0), 1.0, 89.9)
	_wait_ms(_look.blast_ring_ms)
	assert_almost_eq(_view.get_blast_ring_radius(0), 90.0, 0.001)
	assert_gt(_view.get_spark_count(), 0, "Glutfunken")
	_wait_ms(_look.blast_ms)
	assert_eq(_view.get_thermal_shock_count(), 0)


func test_reactions_are_capped() -> void:
	for index in _look.max_thermal_shocks + 2:
		_view.show_thermal_shock(ORIGIN + Vector2(index * 10.0, 0.0), 90.0)
	for index in _look.max_shatter_deaths + 2:
		_view.show_shatter_death(ORIGIN, _targets(1))

	assert_eq(_view.get_thermal_shock_count(), _look.max_thermal_shocks)
	assert_eq(_view.get_shatter_death_count(), _look.max_shatter_deaths)


func test_lights_come_from_the_pool_and_go_out() -> void:
	for index in _look.max_lights + 2:
		_view.show_thermal_shock(ORIGIN, 90.0)

	assert_eq(_view.get_lit_lights().size(), _look.max_lights)
	_wait_ms(_look.light_ms + 20.0)
	assert_eq(_view.get_lit_lights().size(), 0)


func test_reduced_flashing_dims_the_light() -> void:
	_view.show_thermal_shock(ORIGIN, 90.0)
	var full := _view.get_lit_lights()[0].energy
	var settings := InterfaceService.get_settings()
	settings.reduce_flashing = true
	InterfaceService.apply_settings(settings)

	var dimmed := CardReactionView.create(_look)
	add_child_autofree(dimmed)
	dimmed.show_thermal_shock(ORIGIN, 90.0)

	var lit := dimmed.get_lit_lights()
	assert_true(lit.is_empty() or lit[0].energy < full)


func test_bursts_show_as_their_reaction() -> void:
	var bursts: Array[CardReactionBurst] = [
		CardReactionBurst.create(CardReactionBurst.Kind.SHATTER_DEATH, ORIGIN, 150.0, _targets(2)),
		CardReactionBurst.create(CardReactionBurst.Kind.THERMAL_SHOCK, ORIGIN, 90.0, _targets(4)),
	]

	_view.show_bursts(bursts)

	assert_eq(_view.get_shatter_death_count(), 1)
	assert_eq(_view.get_thermal_shock_count(), 1)


func test_in_the_dungeon_the_enemy_views_show_the_reactions() -> void:
	var content := load(CONTENT_PATH) as DungeonContent
	var views := (load(ENEMIES_SCENE_PATH) as PackedScene).instantiate() as DungeonEnemies
	views.setup(content.dungeon_config)
	add_child_autofree(views)
	var reactions := views.get_card_reaction_view()
	assert_not_null(reactions)

	views.show_card_reactions([] as Array[CardReactionBurst])
	assert_eq(reactions.get_thermal_shock_count(), 0)
	views.show_card_reactions(
		(
			[
				CardReactionBurst.create(
					CardReactionBurst.Kind.THERMAL_SHOCK, ORIGIN, 90.0, PackedVector2Array()
				)
			]
			as Array[CardReactionBurst]
		)
	)

	assert_eq(reactions.get_thermal_shock_count(), 1)
