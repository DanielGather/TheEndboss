extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.6 und 15): Laternen und Lichtkreise. Figur 140, Archivar 90,
# Laterne 580 für 30 s, danach 4 s Pause.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"

var lights: DarknessLights


func before_each() -> void:
	var gameplay := load(GAMEPLAY) as ArchivistGameplayConfig
	var centers: Array[Vector2] = [Vector2(216.0, 168.0), Vector2(936.0, 72.0)]
	lights = DarknessLights.create(gameplay.darkness, centers)


func test_one_hit_lights_a_lantern_for_thirty_seconds() -> void:
	assert_eq(lights.get_targets(201).size(), 2)
	assert_true(lights.light(1))
	assert_true(lights.is_burning(1))
	assert_false(lights.is_burning(0))
	lights.advance(15000.0)
	assert_almost_eq(lights.get_burn_share(1), 0.5, 0.001)
	lights.advance(14900.0)
	assert_true(lights.is_burning(1))
	lights.advance(100.0)
	assert_false(lights.is_burning(1))


func test_a_hit_on_a_burning_lantern_refills_its_time() -> void:
	lights.light(1)
	lights.advance(20000.0)
	assert_eq(lights.get_targets(201).size(), 2, "brennend weiter ein Ziel")
	assert_true(lights.light(1))
	assert_almost_eq(lights.get_burn_share(1), 1.0, 0.001)
	lights.advance(29900.0)
	assert_true(lights.is_burning(1))


func test_after_burning_it_rests_four_seconds() -> void:
	lights.light(0)
	lights.advance(30000.0)
	assert_false(lights.light(0))
	assert_eq(lights.get_targets(201)[0].target_id, 202, "nur die andere ist ein Ziel")
	lights.advance(3900.0)
	assert_false(lights.light(0))
	lights.advance(100.0)
	assert_eq(lights.get_targets(201).size(), 2)
	assert_true(lights.light(0))


func test_the_circles_hold_figure_boss_sign_and_burning_lanterns() -> void:
	var player := Vector2(100.0, 900.0)
	var boss := Vector2(912.0, 504.0)
	var circles := lights.get_circles(player, boss, Vector2.INF)
	assert_eq(circles, PackedVector3Array([Vector3(100, 900, 140), Vector3(912, 504, 90)]))
	lights.light(0)
	circles = lights.get_circles(player, boss, Vector2(912.0, 372.0))
	assert_eq(circles[2], Vector3(912, 372, 70))
	assert_eq(circles[3], Vector3(216, 168, 580))
	assert_true(DarknessLights.is_lit(Vector2(230.0, 900.0), circles))
	assert_true(DarknessLights.is_lit(Vector2(500.0, 168.0), circles))
	assert_false(DarknessLights.is_lit(Vector2(700.0, 800.0), circles))


func test_all_can_be_lit_at_once() -> void:
	lights.light_all()
	assert_true(lights.is_burning(0) and lights.is_burning(1))
	assert_eq(lights.get_targets(201).size(), 2)
