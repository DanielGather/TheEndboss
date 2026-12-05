extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.3, Etappe 4): Ohne Höchstzahl zusätzlicher Geschosse
# entscheidet die Leistung. Ab `ElementConfig.projectile_trail_limit` Geschossen in der Luft
# bekommen neue Geschosse keine Funkenspur und keine Element-Verzierung mehr (Kern und Glühen
# bleiben); die Zahl der Geschosse bleibt ungedeckelt.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const ELEMENT_CONFIG_PATH: String = "res://src/config/combat/element_config.tres"

var _weapon: DungeonFireball


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)


func _with_trail_limit(limit: int) -> void:
	var element_config := (load(ELEMENT_CONFIG_PATH) as ElementConfig).duplicate() as ElementConfig
	element_config.projectile_trail_limit = limit
	_weapon.set("_looks", ElementFireballLooks.create(_weapon.sprite_config, element_config))


func _launch(count: int) -> void:
	var flights: Array[FireballFlight] = []
	for index in count:
		var at := Vector2(100.0, 200.0 + 40.0 * index)
		var flight := FireballFlight.launch(at, 0.0, 700.0, DamageRoll.create(5.0, false))
		flight.element = Element.Kind.FROST
		flights.append(flight)
	_weapon.launch_volley(flights)


func _effect_view(projectile: FireballProjectile) -> FireballEffectView:
	return projectile.find_child("EffectView", true, false) as FireballEffectView


func test_the_real_limit_is_valid() -> void:
	var element_config := load(ELEMENT_CONFIG_PATH) as ElementConfig
	assert_eq(element_config.projectile_trail_limit, 24)
	assert_eq(element_config.validate(), [] as Array[String])
	element_config = element_config.duplicate() as ElementConfig
	element_config.projectile_trail_limit = -1
	assert_string_contains(" ".join(element_config.validate()), "projectile_trail_limit")


func test_projectiles_beyond_the_limit_fly_without_trail_and_detail() -> void:
	_with_trail_limit(2)

	_launch(4)

	var projectiles := _weapon.get_projectiles()
	assert_eq(projectiles.size(), 4, "die Zahl bleibt ungedeckelt")
	for index in projectiles.size():
		var is_simple := index >= 2
		var view := _effect_view(projectiles[index])
		assert_not_null(view, str(index))
		if view == null:
			continue
		assert_eq(view.get_trail() == null, is_simple, "Spur %d" % index)
		var detail := projectiles[index].find_child("ElementDetail", true, false)
		assert_eq(detail == null, is_simple, "Verzierung %d" % index)


func test_below_the_limit_every_projectile_keeps_its_trail() -> void:
	_with_trail_limit(24)

	_launch(4)

	for projectile in _weapon.get_projectiles():
		assert_not_null(_effect_view(projectile).get_trail())
