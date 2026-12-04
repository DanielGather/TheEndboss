extends GutTest

# Neu (PRD Elemente und Zustände 4.2, Etappe 1): Die Elemente-Config hat Feuer, Frost und Blitz je
# einmal, mit den Akzentfarben aus dem PRD, und steht im Spielinhalt.

const CONFIG_PATH: String = "res://src/config/combat/element_config.tres"


func _element(kind: Element.Kind) -> ElementDef:
	var element_def := ElementDef.new()
	element_def.element = kind
	element_def.display_name = "X"
	element_def.description = "Y"
	return element_def


func test_the_real_config_is_valid_and_has_the_three_elements() -> void:
	var config := load(CONFIG_PATH) as ElementConfig

	assert_not_null(config)
	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.get_element(Element.Kind.FIRE).display_name, "Feuer")
	assert_eq(config.get_element(Element.Kind.FROST).display_name, "Frost")
	assert_eq(config.get_element(Element.Kind.LIGHTNING).display_name, "Blitz")
	assert_null(config.get_element(Element.Kind.NONE))


func test_the_accent_colors_are_those_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as ElementConfig

	for pair: Array in [
		[Element.Kind.FIRE, Color("ff7a2f")],
		[Element.Kind.FROST, Color("9ff3ea")],
		[Element.Kind.LIGHTNING, Color("f4e04d")],
	]:
		var accent := config.get_element(pair[0]).accent_color
		assert_true(accent.is_equal_approx(pair[1]), str(pair[0]))


func test_the_game_content_carries_the_config() -> void:
	var content := SaveFixture.load_content()

	assert_not_null(content.element_config)
	assert_eq(content.element_config.resource_path, CONFIG_PATH)


func test_a_missing_or_doubled_element_is_reported() -> void:
	var config := ElementConfig.new()
	config.elements = (
		[_element(Element.Kind.FIRE), _element(Element.Kind.FIRE), _element(Element.Kind.FROST)]
		as Array[ElementDef]
	)

	var problems := "\n".join(config.validate())

	assert_string_contains(problems, "FIRE steht 2-mal")
	assert_string_contains(problems, "LIGHTNING steht 0-mal")
	assert_false(problems.contains("FROST"))


func test_an_element_needs_a_kind_a_name_a_text_a_visible_color_and_a_look() -> void:
	var element_def := ElementDef.new()
	element_def.element = Element.Kind.NONE
	element_def.accent_color = Color(1, 1, 1, 0)

	assert_eq(element_def.validate().size(), 5)
