extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 8.1 und 8.2): Die Optik von Splittertod und
# Thermoschock steht im `CardReactionLook` am `DungeonAbilitiesConfig` (Regel 8). Der echte Look und
# die Vorgaben sind gültig, kaputte Werte melden sich, auch über die Fähigkeiten-Config.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func test_the_real_look_is_valid() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig

	assert_not_null(abilities.card_reaction_look)
	assert_eq(abilities.card_reaction_look.validate(), [] as Array[String])


func test_the_default_look_is_valid() -> void:
	assert_eq(CardReactionLook.new().validate(), [] as Array[String])


func test_a_broken_look_is_reported() -> void:
	var look := CardReactionLook.new()
	look.shard_flight_ms = 0.0
	look.shard_trail_share = 1.5
	look.steam_rise_px = -1.0
	look.max_thermal_shocks = 0
	look.ice_chunk_count = -1

	assert_eq(look.validate().size(), 5)


func test_a_broken_look_is_reported_by_the_abilities() -> void:
	var abilities := (
		(load(ABILITIES_PATH) as DungeonAbilitiesConfig).duplicate() as DungeonAbilitiesConfig
	)
	abilities.card_reaction_look = CardReactionLook.new()
	abilities.card_reaction_look.blast_ring_ms = -5.0

	var reported := abilities.validate().filter(
		func(problem: String) -> bool:
			return problem.begins_with("card_reaction_look: blast_ring_ms")
	)
	assert_eq(reported.size(), 1)
