extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.4, Etappe 4): Wie ein Item mit Qualität aussieht:
# Randfarbe ab Gut, Name "Kupferring (Meisterwerk)", Zeile "Qualität: Meisterwerk (+20 %)" und bei
# einem Kunstwerk der Effekt mit Erklärung. Alle Texte und Maße stehen in der `QualityConfig`.

const TIER := ItemQuality.Tier

var _game_content: GameContent


func before_all() -> void:
	_game_content = load("res://src/config/game_content.tres") as GameContent


func _item(item_id: String) -> GridEquipmentItemDef:
	return _game_content.get_item(item_id) as GridEquipmentItemDef


func test_a_normal_item_has_no_special_look() -> void:
	assert_null(QualityLook.create(_item("copper_ring"), TIER.NORMAL, "", _game_content))


func test_a_frame_never_has_a_quality_look() -> void:
	assert_null(QualityLook.create(_item("copper_setting_frame"), TIER.GOOD, "", _game_content))


func test_a_masterwork_ring_has_its_color_name_and_line() -> void:
	var look := QualityLook.create(_item("copper_ring"), TIER.MASTERWORK, "", _game_content)

	assert_eq(look.tier, TIER.MASTERWORK)
	assert_eq(look.color, Color("9b6bff"))
	assert_eq(look.name_text, "Kupferring (Meisterwerk)")
	assert_eq(look.lines, ["Qualität: Meisterwerk (+20 %)"] as Array[String])
	assert_false(look.is_artwork)


func test_each_tier_has_its_name_color_and_bonus() -> void:
	var expected: Dictionary[ItemQuality.Tier, Array] = {
		TIER.GOOD: ["Gut", "5fd35f", "+5 %"],
		TIER.FINE: ["Erlesen", "4fa3ff", "+10 %"],
		TIER.MASTERWORK: ["Meisterwerk", "9b6bff", "+20 %"],
	}
	for tier in expected:
		var look := QualityLook.create(_item("copper_necklace"), tier, "", _game_content)

		assert_eq(look.name_text, "Kupferkette (%s)" % expected[tier][0])
		assert_eq(look.color, Color(expected[tier][1]))
		assert_eq(look.lines[0], "Qualität: %s (%s)" % [expected[tier][0], expected[tier][2]])


func test_an_artwork_names_its_effect_and_explains_it() -> void:
	var look := QualityLook.create(_item("copper_ring"), TIER.ARTWORK, "twin_fire", _game_content)

	var effect := _game_content.artwork_effect_pool.get_effect("twin_fire")
	assert_true(look.is_artwork)
	assert_eq(look.color, Color("ffc23d"))
	assert_eq(look.name_text, "Kupferring (Kunstwerk)")
	assert_eq(
		look.lines,
		(
			[
				"Qualität: Kunstwerk (+30 %)",
				"Kunstwerk-Effekt: Zwillingsfeuer",
				effect.describe(),
				# Seit PRD Kettenblitz/Pulsschlag, Etappe 10: Zwillingsfeuer hängt am Geschoss.
				"Wirkt nicht mit Kettenblitz, Pulsschlag, Glutstrahl, Glutgeister, Runenmine",
			]
			as Array[String]
		)
	)


func test_an_artwork_with_an_unknown_effect_still_shows_the_quality() -> void:
	var look := QualityLook.create(_item("copper_ring"), TIER.ARTWORK, "unbekannt", _game_content)

	assert_eq(look.lines, ["Qualität: Kunstwerk (+30 %)"] as Array[String])


func test_the_border_and_glow_come_from_the_config() -> void:
	var look := QualityLook.create(_item("copper_ring"), TIER.GOOD, "", _game_content)

	assert_eq(look.border_width_px, _game_content.quality_config.grid_border_width_px)
	assert_eq(look.glow_alpha, _game_content.quality_config.artwork_glow_alpha)
