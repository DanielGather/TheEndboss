extends GutTest

# Neu (PRD Elemente und Zustände 4.1, Etappe 1): Element aus den Tags einer Fähigkeit, höchstens ein
# Element-Tag je Fähigkeit.


func test_the_element_comes_from_the_tags() -> void:
	assert_eq(Element.from_tags(0), Element.Kind.NONE)
	assert_eq(Element.from_tags(AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.AREA), Element.Kind.NONE)
	assert_eq(Element.from_tags(AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE), Element.Kind.FIRE)
	assert_eq(Element.from_tags(AbilityTag.Tag.FROST), Element.Kind.FROST)
	assert_eq(
		Element.from_tags(AbilityTag.Tag.AURA | AbilityTag.Tag.LIGHTNING), Element.Kind.LIGHTNING
	)


func test_each_element_has_its_own_tag() -> void:
	assert_eq(Element.get_tag(Element.Kind.NONE), 0)
	assert_eq(Element.get_tag(Element.Kind.FIRE), AbilityTag.Tag.FIRE)
	assert_eq(Element.get_tag(Element.Kind.FROST), AbilityTag.Tag.FROST)
	assert_eq(Element.get_tag(Element.Kind.LIGHTNING), AbilityTag.Tag.LIGHTNING)
	assert_eq(
		Element.count_tags(AbilityTag.Tag.FIRE | AbilityTag.Tag.FROST | AbilityTag.Tag.AREA), 2
	)


func test_traits_name_their_element() -> void:
	var traits := AbilityTraits.new()
	traits.tags = AbilityTag.Tag.AREA | AbilityTag.Tag.LIGHTNING

	assert_eq(traits.get_element(), Element.Kind.LIGHTNING)
	assert_eq(traits.validate(), [] as Array[String])


func test_traits_with_two_elements_are_invalid() -> void:
	var traits := AbilityTraits.new()
	traits.tags = AbilityTag.Tag.FIRE | AbilityTag.Tag.FROST

	assert_eq(traits.validate().size(), 1)
	assert_string_contains(traits.validate()[0], "höchstens ein Element")
