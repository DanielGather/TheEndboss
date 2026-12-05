extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7): Jedes Element hat ein Aussehen (`ElementLook`), nur
# Optik: Farben, Deckkraft, Größe und Tempo des Zustands am Körper und wie viel größer er am Boss
# ist.

const CONFIG_PATH: String = "res://src/config/combat/element_config.tres"


func test_every_element_of_the_real_config_has_a_valid_look() -> void:
	var config := load(CONFIG_PATH) as ElementConfig

	for kind: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		var element_def := config.get_element(kind)
		assert_not_null(element_def.look, "Aussehen für %s" % element_def.display_name)
		assert_eq(element_def.look.validate(), [] as Array[String], element_def.display_name)
	assert_eq(config.validate(), [] as Array[String])


func test_an_element_without_look_is_rejected() -> void:
	var element_def := (load(CONFIG_PATH) as ElementConfig).get_element(Element.Kind.FROST)
	var copy := element_def.duplicate() as ElementDef
	copy.look = null

	assert_false(copy.validate().is_empty())


func test_bad_values_are_rejected() -> void:
	var look := ElementLook.new()
	look.condition_opacity = 1.5
	look.pattern_size = 0.0
	look.motion_speed = -1.0
	look.rim_width = -1.0
	look.boss_pattern_factor = 0.5

	assert_eq(look.validate().size(), 5)


func test_the_states_differ_in_motion_not_only_in_color() -> void:
	var config := load(CONFIG_PATH) as ElementConfig
	var fire := config.get_element(Element.Kind.FIRE).look
	var frost := config.get_element(Element.Kind.FROST).look
	var lightning := config.get_element(Element.Kind.LIGHTNING).look

	assert_gt(fire.motion_speed, frost.motion_speed, "Flammen flackern, Reif kriecht langsam")
	assert_gt(lightning.motion_speed, fire.motion_speed, "Entladungen zucken am schnellsten")
