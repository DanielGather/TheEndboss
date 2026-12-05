extends GutTest

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Geschoss, Einschlag und Höhepunkt je Element
# (`ElementLook`) und die Obergrenzen der Höhepunkte (`ElementConfig`). Frost und Blitz haben ein
# eigenes Geschoss mit eigener Form (Kristallsplitter, Entladungen), Feuer bleibt wie heute.

const CONFIG_PATH: String = "res://src/config/combat/element_config.tres"

var _config: ElementConfig


func before_each() -> void:
	_config = load(CONFIG_PATH) as ElementConfig


func _look(kind: Element.Kind) -> ElementLook:
	return _config.get_element(kind).look


func test_fire_keeps_the_fireball_of_today() -> void:
	assert_null(_look(Element.Kind.FIRE).projectile)
	assert_eq(_look(Element.Kind.FIRE).projectile_detail, ElementLook.Detail.NONE)


func test_frost_and_lightning_have_own_projectiles_with_own_shapes() -> void:
	var frost := _look(Element.Kind.FROST)
	var lightning := _look(Element.Kind.LIGHTNING)

	assert_not_null(frost.projectile)
	assert_not_null(lightning.projectile)
	assert_eq(frost.projectile.validate(), [] as Array[String])
	assert_eq(lightning.projectile.validate(), [] as Array[String])
	assert_eq(frost.projectile_detail, ElementLook.Detail.CRYSTALS)
	assert_eq(lightning.projectile_detail, ElementLook.Detail.ARCS)
	assert_gt(frost.impact_ring_radius, 0.0, "Reifring am Boden")
	assert_gt(lightning.impact_fork_count, 0, "Blitzverästelung")
	assert_gt(lightning.impact_flash_factor, 1.0, "kurzer heller Blitz")


func test_only_shatter_and_lightning_strike_light_up_the_surroundings() -> void:
	assert_eq(_look(Element.Kind.FIRE).highlight_light_energy, 0.0)
	assert_gt(_look(Element.Kind.FROST).highlight_light_energy, 0.0)
	assert_gt(_look(Element.Kind.LIGHTNING).highlight_light_energy, 0.0)
	assert_gt(_look(Element.Kind.FROST).freeze_grow_s, 0.0, "der Eisblock wächst zu")


func test_the_caps_of_the_highlights_are_valid() -> void:
	assert_gt(_config.max_highlights_per_element, 0)
	assert_gt(_config.max_highlight_lights, 0)
	assert_gt(_config.particle_enemy_limit, 0)
	assert_between(_config.reduced_flash_factor, 0.0, 0.5, "Blitzen verringern dämpft deutlich")
	# Nachbesserung 7b: höchstens drei Wechsel je Sekunde (Grenze für Lichtblitze, WCAG 2.3.1).
	assert_eq(_config.reduced_flicker_max_per_s, 3.0)
	assert_eq(_config.validate(), [] as Array[String])


func test_bad_values_of_projectile_impact_and_highlight_are_rejected() -> void:
	var look := ElementLook.new()
	look.projectile_detail_count = -1
	look.projectile_detail_length = 0.0
	look.impact_ring_radius = -1.0
	look.impact_fork_count = -1
	look.impact_flash_factor = -0.5
	look.highlight_duration_s = 0.0
	look.highlight_piece_count = 0
	look.highlight_light_energy = -1.0
	look.freeze_grow_s = -1.0

	assert_eq(look.validate().size(), 9)


func test_bad_caps_are_rejected() -> void:
	var config := _config.duplicate() as ElementConfig
	config.max_highlights_per_element = 0
	config.max_highlight_lights = -1
	config.particle_enemy_limit = -1
	config.reduced_flash_factor = 1.5
	config.reduced_flicker_max_per_s = 0.0

	assert_eq(config.validate().size(), 5)
