extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 3.2, Etappe 1): Beim Herstellen eines Rahmens
# würfelt der Juwelier dessen Typ mit dem übergebenen Zufall und merkt ihn an der Instanz; Schmuck
# bekommt keinen. Keil = Rahmen ab Level 1 aus 20 Kupferbarren; Kupferring = Schmuck aus 2.

const WEDGE := "craft_copper_wedge_frame"
const RING := "craft_copper_ring"
const INGOT := "ingot_copper"

var _content: GameContent


func before_all() -> void:
	_content = JewelerFixture.content()


func _craft(recipe_id: String, seed_value: int = 1) -> JewelerResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return (
		JewelerCraft.craft(
			JewelerFixture.state([[INGOT, 20]]), JewelerFixture.STATION_ID, recipe_id, rng, _content
		)
		as JewelerResult
	)


func test_a_crafted_frame_gets_a_rolled_type() -> void:
	var result := _craft(WEDGE)

	assert_true(result.is_ok)
	var type_id: String = result.state.frame_types.get(result.instance_id, "")
	assert_not_null(_content.frame_types.get_type(type_id), "ein Typ der Config: %s" % type_id)
	assert_eq(result.frame_type_id, type_id)


func test_the_type_comes_from_the_given_random() -> void:
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.seed = 5
	var expected := FrameTypeRoll.roll(_content.frame_types, expected_rng)

	assert_eq(_craft(WEDGE, 5).frame_type_id, expected)


func test_jewelry_gets_no_type() -> void:
	var result := _craft(RING)

	assert_false(result.state.frame_types.has(result.instance_id))
	assert_eq(result.frame_type_id, "")


func test_earlier_types_stay() -> void:
	var state := JewelerFixture.state([[INGOT, 20]])
	state.frame_types = {"old-1": "leben"} as Dictionary[String, String]

	var result := (
		JewelerCraft.craft(
			state, JewelerFixture.STATION_ID, WEDGE, RandomNumberGenerator.new(), _content
		)
		as JewelerResult
	)

	assert_eq(result.state.frame_types.get("old-1", ""), "leben")
	assert_eq(result.state.frame_types.size(), 2)
	assert_eq(state.frame_types.size(), 1, "der alte Zustand bleibt")
