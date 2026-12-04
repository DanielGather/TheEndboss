extends GutTest

# Neu (PRD Elemente und Zustände 6.5, offen aus Nachbesserung 7b): „Blitzen verringern“ dämpft auch
# die Zustände am Körper: Das Material der Zustände bekommt den Faktor `reduced_flash_factor` auf
# das Flackern des Brands und das Aufhellen des Schocks und höchstens `reduced_flicker_max_per_s`
# Wechsel je Sekunde für das Zucken und die springenden Entladungen. Ohne die Einstellung bleibt
# alles wie bisher (Faktor 1, keine Grenze).

const CONFIG_PATH: String = "res://src/config/combat/element_config.tres"


func test_reduced_flashing_damps_the_conditions_on_the_body() -> void:
	var elements := load(CONFIG_PATH) as ElementConfig

	var material := ConditionLookMaterial.build(elements, false, true)

	assert_almost_eq(
		float(material.get_shader_parameter("flash_factor")), elements.reduced_flash_factor, 0.0001
	)
	assert_almost_eq(
		float(material.get_shader_parameter("max_changes_per_s")),
		elements.reduced_flicker_max_per_s,
		0.0001
	)


func test_without_the_setting_nothing_is_damped() -> void:
	var elements := load(CONFIG_PATH) as ElementConfig

	var material := ConditionLookMaterial.build(elements, true, false)

	assert_almost_eq(float(material.get_shader_parameter("flash_factor")), 1.0, 0.0001)
	assert_almost_eq(float(material.get_shader_parameter("max_changes_per_s")), 0.0, 0.0001)
