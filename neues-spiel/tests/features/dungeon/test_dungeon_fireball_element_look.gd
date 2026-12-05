extends GutTest

# Neu (PRD Elemente und Zustände 7, Etappe 6; Etappe 7a): Ein Feuerball mit Wechsel-Rune hat das
# Geschoss seines Elements aus der `ElementConfig` (`ElementLook.projectile`): Frost ein Eiskern mit
# Kristallsplittern, Blitz ein gleißender Kern mit Entladungen. Feuer bleibt wie heute. Ein Element
# ohne eigenes Geschoss bekommt das Feuer-Aussehen getönt in seiner Akzentfarbe (Rückfall).

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const ELEMENT_CONFIG_PATH: String = "res://src/config/combat/element_config.tres"
const TOLERANCE: float = 0.001

var _weapon: DungeonFireball


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _element_config() -> ElementConfig:
	return load(ELEMENT_CONFIG_PATH) as ElementConfig


func _launch(element: Element.Kind, at: Vector2 = Vector2(100.0, 500.0)) -> void:
	var flight := FireballFlight.launch(at, 0.0, 700.0, DamageRoll.create(5.0, false))
	flight.element = element
	_weapon.launch_volley([flight] as Array[FireballFlight])


func test_a_tinted_color_takes_hue_from_the_tint_and_keeps_brightness() -> void:
	var fire := Color(0.95, 0.36, 0.06, 0.8)
	var frost := _element_config().get_element(Element.Kind.FROST).accent_color

	var tinted := FireballEffectLookConfig.tint_color(fire, frost)

	assert_almost_eq(tinted.h, frost.h, TOLERANCE)
	assert_almost_eq(tinted.s, fire.s * frost.s, TOLERANCE)
	assert_almost_eq(tinted.v, fire.v, TOLERANCE)
	assert_almost_eq(tinted.a, fire.a, TOLERANCE)


func test_fire_keeps_the_configured_look() -> void:
	assert_same(_weapon.get_sprite_config_for(Element.Kind.FIRE), _weapon.sprite_config)
	assert_same(_weapon.get_sprite_config_for(Element.Kind.NONE), _weapon.sprite_config)


func test_frost_and_lightning_get_their_own_projectile_look() -> void:
	for kind: Element.Kind in [Element.Kind.FROST, Element.Kind.LIGHTNING]:
		var sprite_config := _weapon.get_sprite_config_for(kind)
		assert_same(sprite_config.effect_look, _element_config().get_element(kind).look.projectile)
		assert_true(sprite_config.use_effect_look)
	assert_almost_eq(
		_weapon.sprite_config.effect_look.glow_color.h,
		Color(0.95, 0.36, 0.06).h,
		0.05,
		"Original bleibt"
	)


func test_an_element_without_own_projectile_falls_back_to_the_tint() -> void:
	var frost := ElementDef.new()
	frost.element = Element.Kind.FROST
	frost.accent_color = _element_config().get_element(Element.Kind.FROST).accent_color
	frost.look = ElementLook.new()
	var element_config := ElementConfig.new()
	element_config.elements = [frost] as Array[ElementDef]
	var looks := ElementFireballLooks.create(_weapon.sprite_config, element_config)

	var look := looks.sprite_config_for(Element.Kind.FROST).effect_look

	assert_almost_eq(look.glow_color.h, frost.accent_color.h, TOLERANCE)


func test_a_frost_projectile_carries_its_crystals() -> void:
	_launch(Element.Kind.FROST)

	var projectile := _weapon.get_projectiles()[0]

	assert_same(projectile.get("_config"), _weapon.get_sprite_config_for(Element.Kind.FROST))
	var detail := projectile.find_child("ElementDetail", true, false) as ElementProjectileDetail
	assert_not_null(detail)
	assert_eq(detail.get_shape(), ElementLook.Detail.CRYSTALS)


func test_a_fire_projectile_has_no_detail() -> void:
	_launch(Element.Kind.FIRE)

	assert_null(_weapon.get_projectiles()[0].find_child("ElementDetail", true, false))


func test_each_impact_takes_the_element_of_its_own_fireball() -> void:
	_launch(Element.Kind.LIGHTNING)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("0", Vector2(200.0, 500.0), 24.0)]

	_weapon.advance(100.0, targets, Vector2(3000.0, 1688.0))

	var impact := _weapon.get_impacts()[0]
	assert_same(impact.get("_config"), _weapon.get_sprite_config_for(Element.Kind.LIGHTNING))
	assert_eq(impact.get_element_look(), _element_config().get_element(Element.Kind.LIGHTNING).look)
