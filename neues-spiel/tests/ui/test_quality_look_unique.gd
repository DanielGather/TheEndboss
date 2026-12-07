extends GutTest

# Item-Umbau Teil 3, Etappe 4 (PRD Boss-Ressourcen und Unikate 5.1): der Look eines Unikats, auch
# ohne Qualität. Erwartet aus den Configs: Rand und Name in Orange (1, 0,53, 0,2), Gut = +5 %, der
# Preis als rote Zeile unter dem Effekt.

const TIER := ItemQuality.Tier
const ORANGE := Color(1.0, 0.53, 0.2)

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _gloves() -> GridEquipmentItemDef:
	return _content.get_item("unique_splinter_gloves") as GridEquipmentItemDef


func test_a_normal_unique_still_has_its_look() -> void:
	var look := QualityLook.create_unique(_gloves(), TIER.NORMAL, _content)

	assert_true(look.is_unique)
	assert_eq(look.color, ORANGE)
	assert_eq(look.accent_color, _gloves().unique.accent_color)
	assert_eq(look.name_text, "Splitterhandschuhe")
	assert_eq(
		look.lines,
		(
			[
				"Effekt: +2 Geschosse mit vollem Schaden für jeden Zauber mit Geschossen.",
				(
					"Preis: Zauber mit Geschossen treffen nie kritisch; „Alles auf Krit“ wirkt bei "
					+ "ihnen nicht."
				),
			]
			as Array[String]
		)
	)
	assert_eq(look.danger_lines, [look.lines[1]] as Array[String])
	assert_false(look.is_artwork)


func test_a_good_unique_names_its_quality_first() -> void:
	var look := QualityLook.create_unique(_gloves(), TIER.GOOD, _content)

	assert_eq(look.name_text, "Splitterhandschuhe (Gut)")
	assert_eq(look.lines[0], "Qualität: Gut (+5 %)")
	assert_eq(look.lines.size(), 3)
	assert_eq(look.danger_lines, [look.lines[2]] as Array[String])


func test_the_rune_line_names_the_gloves_only_for_all_on_crit() -> void:
	var runes := _content.runes
	var worn: Array[GridEquipmentItemDef] = [_gloves()]
	var config := _content.gear_affixes.unique

	assert_eq(
		UniqueTexts.describe_rune_crit_block(
			runes.get_support_rune(&"all_on_crit"), worn, config, runes.ui
		),
		"Wirkt nicht bei Zaubern mit dem Tag „Projektil“, solange du Splitterhandschuhe trägst."
	)
	assert_eq(
		UniqueTexts.describe_rune_crit_block(
			runes.get_support_rune(&"pierce"), worn, config, runes.ui
		),
		""
	)
	assert_eq(
		UniqueTexts.describe_rune_crit_block(
			runes.get_support_rune(&"all_on_crit"),
			[] as Array[GridEquipmentItemDef],
			config,
			runes.ui
		),
		""
	)
