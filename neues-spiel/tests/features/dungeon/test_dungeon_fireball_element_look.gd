extends GutTest

# Neu (PRD Elemente und Zustände 7, Etappe 6): Bis Etappe 7a eigene Geschosse bringt, zeigt ein
# Feuerball mit Wechsel-Rune das Feuer-Aussehen getönt in der Akzentfarbe seines Elements
# (`ElementConfig`): Farbton aus der Akzentfarbe, Helligkeit und Deckkraft aus der Feuer-Farbe.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const ELEMENT_CONFIG_PATH: String = "res://src/config/combat/element_config.tres"
const TOLERANCE: float = 0.001

var _weapon: DungeonFireball


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _accent(kind: Element.Kind) -> Color:
	return (load(ELEMENT_CONFIG_PATH) as ElementConfig).get_element(kind).accent_color


func test_a_tinted_color_takes_hue_from_the_tint_and_keeps_brightness() -> void:
	var fire := Color(0.95, 0.36, 0.06, 0.8)
	var frost := _accent(Element.Kind.FROST)

	var tinted := FireballEffectLookConfig.tint_color(fire, frost)

	assert_almost_eq(tinted.h, frost.h, TOLERANCE)
	assert_almost_eq(tinted.s, fire.s * frost.s, TOLERANCE)
	assert_almost_eq(tinted.v, fire.v, TOLERANCE)
	assert_almost_eq(tinted.a, fire.a, TOLERANCE)


func test_fire_keeps_the_configured_look() -> void:
	assert_same(_weapon.get_sprite_config_for(Element.Kind.FIRE), _weapon.sprite_config)
	assert_same(_weapon.get_sprite_config_for(Element.Kind.NONE), _weapon.sprite_config)


func test_frost_and_lightning_get_a_tinted_copy() -> void:
	var original := _weapon.sprite_config.effect_look
	for kind: Element.Kind in [Element.Kind.FROST, Element.Kind.LIGHTNING]:
		var look := _weapon.get_sprite_config_for(kind).effect_look
		assert_ne(look, original)
		assert_almost_eq(look.glow_color.h, _accent(kind).h, TOLERANCE)
		assert_almost_eq(look.impact_color.h, _accent(kind).h, TOLERANCE)
		assert_almost_eq(look.core_radius, original.core_radius, TOLERANCE, "nur die Farben")
	assert_almost_eq(original.glow_color.h, Color(0.95, 0.36, 0.06).h, 0.05, "Original bleibt")


func test_projectile_and_impact_of_a_frost_fireball_use_the_tinted_look() -> void:
	var flight := FireballFlight.launch(
		Vector2(100.0, 500.0), 0.0, 700.0, DamageRoll.create(5.0, false)
	)
	flight.element = Element.Kind.FROST
	_weapon.launch_volley([flight] as Array[FireballFlight])
	var frost_config := _weapon.get_sprite_config_for(Element.Kind.FROST)

	assert_same(_weapon.get_projectiles()[0].get("_config"), frost_config)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("0", Vector2(200.0, 500.0), 24.0)]
	_weapon.advance(100.0, targets, Vector2(3000.0, 1688.0))
	assert_same(_weapon.get_impacts()[0].get("_config"), frost_config)
