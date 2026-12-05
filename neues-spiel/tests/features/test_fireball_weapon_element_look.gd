extends FireballWeaponTestCase

# Neu (PRD Elemente und Zustände 6.5, Etappe 7a): Im Boss-Kampf sieht der Feuerball mit Wechsel-Rune
# aus wie sein Element (`BossFireballBoost.element`): eigenes Geschoss mit Splittern bzw.
# Entladungen, eigener Einschlag. Der zweite Feuerball des Zwillingsfeuers ist ein Kunstwerk und
# bleibt Feuer, wie seine Treffer.

const ELEMENT_CONFIG_PATH: String = "res://src/config/combat/element_config.tres"


func _boost(element: Element.Kind) -> BossFireballBoost:
	var boost := BossFireballBoost.new()
	boost.element = element
	return boost


func _frost_look() -> ElementLook:
	return (load(ELEMENT_CONFIG_PATH) as ElementConfig).get_element(Element.Kind.FROST).look


func test_a_frost_rune_gives_the_frost_projectile() -> void:
	weapon.boost = _boost(Element.Kind.FROST)

	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	var projectile := weapon.get_projectiles()[0]
	var config := projectile.get("_config") as FireballSpriteConfig
	assert_same(config.effect_look, _frost_look().projectile)
	assert_not_null(projectile.find_child("ElementDetail", true, false))


func test_without_rune_the_fireball_stays_fire() -> void:
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	assert_same(weapon.get_projectiles()[0].get("_config"), weapon.sprite_config)


func test_the_impact_of_a_lightning_fireball_is_lightning() -> void:
	weapon.boost = _boost(Element.Kind.LIGHTNING)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	advance_until_resolved(target_at(Vector2(600.0, 400.0), 30.0))

	var impact := weapon.get_impacts()[0]
	var lightning := (load(ELEMENT_CONFIG_PATH) as ElementConfig).get_element(
		Element.Kind.LIGHTNING
	)
	assert_same(impact.get_element_look(), lightning.look)


func test_the_twin_of_an_artwork_stays_fire() -> void:
	weapon.boost = _boost(Element.Kind.FROST)
	var twin := FlightFixture.flight_at(Vector2(300.0, 400.0))
	twin.is_twin = true

	assert_eq(weapon.get_element_of(twin), Element.Kind.FIRE)
	assert_eq(weapon.get_element_of(FlightFixture.flight_at(Vector2.ZERO)), Element.Kind.FROST)
