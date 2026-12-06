extends GutTest
## Qualität und Sockel beim Fund (PRD Item-Affixe 4.7): die Chancen an `QualityTierDef.find_chance`
## und `SocketConfig.find_socket_chances`. Echte Werte von Hand aus dem PRD, darüber die
## Ablehnungsfälle mit gebauten Instanzen.

const QUALITY_PATH: String = "res://src/config/crafting/quality_config.tres"
const CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_a_found_piece_is_normal_good_fine_masterwork_or_artwork() -> void:
	var quality := load(QUALITY_PATH) as QualityConfig

	assert_almost_eq(quality.get_find_chance(ItemQuality.Tier.NORMAL), 0.60, 0.00001)
	assert_almost_eq(quality.get_find_chance(ItemQuality.Tier.GOOD), 0.25, 0.00001)
	assert_almost_eq(quality.get_find_chance(ItemQuality.Tier.FINE), 0.10, 0.00001)
	assert_almost_eq(quality.get_find_chance(ItemQuality.Tier.MASTERWORK), 0.04, 0.00001)
	assert_almost_eq(quality.get_find_chance(ItemQuality.Tier.ARTWORK), 0.01, 0.00001, "Daniel")


func test_find_chances_above_one_hundred_percent_are_rejected() -> void:
	var quality := (load(QUALITY_PATH) as QualityConfig).duplicate(true) as QualityConfig
	quality.get_tier_def(ItemQuality.Tier.GOOD).find_chance = 0.9

	assert_has(
		quality.validate(), "Die Summe der Fund-Chancen darf 100 % nicht übersteigen (ist 1.05)."
	)


func test_normal_has_no_find_chance_of_its_own() -> void:
	var tier_def := QualityTierDef.new()
	tier_def.display_name = "Normal"
	tier_def.find_chance = 0.5

	assert_has(tier_def.validate(), "find_chance muss bei Normal 0 sein, Normal ist der Rest.")


func test_a_found_piece_has_no_socket_one_or_two() -> void:
	var sockets := (load(CONTENT_PATH) as GameContent).socket_config
	var expected: Array[float] = [0.5, 0.4, 0.1]

	assert_eq(sockets.find_socket_chances, expected)
	assert_eq(sockets.validate(), [] as Array[String])


func test_socket_chances_must_add_up_to_one_and_fit_the_maximum() -> void:
	var sockets := SocketConfig.new()
	sockets.find_socket_chances = [0.5, 0.4]
	assert_has(sockets.validate(), "find_socket_chances muss zusammen 1 ergeben (ist 0.9).")

	sockets.find_socket_chances = [0.2, 0.2, 0.2, 0.2, 0.1, 0.1]
	assert_has(sockets.validate(), "find_socket_chances braucht 1 bis 5 Werte (hat 6).")

	sockets.find_socket_chances = [1.5, -0.5]
	assert_has(sockets.validate(), "find_socket_chances[1] darf nicht negativ sein.")
