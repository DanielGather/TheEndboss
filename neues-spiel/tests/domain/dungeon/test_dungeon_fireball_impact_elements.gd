extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Jeder Einschlag eines Schritts kennt sein Element
# (`DungeonFireballStep.impact_elements`, gleich lang wie `impact_positions`), damit ein
# Frost-Feuerball wie Frost einschlägt, auch wenn im selben Bild ein anderer einschlägt.

const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"
const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func _flight(element: Element.Kind, at: Vector2, angle_rad: float = 0.0) -> FireballFlight:
	var flight := FireballFlight.launch(at, angle_rad, 700.0, DamageRoll.create(5.0, false))
	flight.element = element
	return flight


func test_the_impact_at_a_hit_carries_the_element_of_its_fireball() -> void:
	var shots := DungeonFireballShots.create(load(FIREBALL_CONFIG_PATH) as FireballConfig)
	shots.launch_volley(
		[_flight(Element.Kind.FROST, Vector2(100.0, 500.0))] as Array[FireballFlight]
	)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("0", Vector2(200.0, 500.0), 24.0)]

	var step := shots.advance(100.0, targets, WORLD, Vector2.ZERO, Vector2.ZERO)

	assert_eq(step.impact_positions.size(), 1)
	assert_eq(step.impact_elements, [Element.Kind.FROST] as Array[Element.Kind])


func test_two_fireballs_of_different_elements_keep_their_own_impacts() -> void:
	var shots := DungeonFireballShots.create(load(FIREBALL_CONFIG_PATH) as FireballConfig)
	(
		shots
		. launch_volley(
			(
				[
					_flight(Element.Kind.LIGHTNING, Vector2(100.0, 500.0)),
					_flight(Element.Kind.FIRE, Vector2(WORLD.x - 5.0, 900.0)),
				]
				as Array[FireballFlight]
			)
		)
	)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("0", Vector2(200.0, 500.0), 24.0)]

	var step := shots.advance(100.0, targets, WORLD, Vector2.ZERO, Vector2.ZERO)

	assert_eq(step.impact_elements.size(), step.impact_positions.size())
	assert_has(step.impact_elements, Element.Kind.LIGHTNING)
	assert_has(step.impact_elements, Element.Kind.FIRE, "der zweite verlässt die Welt")
