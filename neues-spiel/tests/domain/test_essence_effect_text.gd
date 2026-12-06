extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen 2, 4): die Zeilen zur Wirkung einer Essenz über die Qualität
# hinaus, aus essence_config.tres.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _lines(essence_id: String) -> Array[String]:
	var config := _content.essence_config
	return EssenceEffectText.build_lines(config.get_essence(essence_id), config)


func test_the_small_essence_brings_nothing_beyond_quality() -> void:
	assert_eq(_lines("essence_small"), [] as Array[String])


func test_the_medium_essence_refines_with_a_chance() -> void:
	assert_eq(_lines("essence_medium"), ["Veredelung: 1 Wert +10 %, Chance 25 %"] as Array[String])


func test_the_glorious_essence_names_both_socket_chances() -> void:
	assert_eq(
		_lines("essence_glorious"),
		(
			[
				"Veredelung: 3 Werte +20 %",
				"Extra-Sockel +2: Chance 25 %",
				"Extra-Sockel +1: Chance 75 %",
			]
			as Array[String]
		)
	)
