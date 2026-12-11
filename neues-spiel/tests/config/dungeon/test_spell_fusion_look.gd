extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.5): Die Optik der Sonnenkorona und der Feuerdrachen
# steht im `SpellFusionLook` an ihrer Verschmelzung (Regel 8). Die echten Verschmelzungen haben
# einen gültigen Look, die Vorgaben sind gültig, kaputte Werte melden sich, auch über die
# Verschmelzung.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func test_the_sun_corona_and_the_fire_drakes_have_valid_looks() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	for option_id: String in ["beam_sun_corona", "spirits_fire_drakes"]:
		var fusion := abilities.get_upgrade(option_id).effect as SpellFusionEffect

		assert_not_null(fusion.look, option_id)
		assert_eq(fusion.look.validate(), [] as Array[String], option_id)


func test_the_default_look_is_valid() -> void:
	assert_eq(SpellFusionLook.new().validate(), [] as Array[String])


func test_a_fusion_without_a_look_uses_the_defaults() -> void:
	assert_not_null(SpellFusionEffect.new().get_look())


func test_a_broken_look_is_reported() -> void:
	var look := SpellFusionLook.new()
	look.ray_ms = 0.0
	look.ray_grow_share = 1.5
	look.drake_rise_px = -1.0
	look.max_rays = 0
	look.drake_tail_points = 1
	look.max_lights = -1

	assert_eq(look.validate().size(), 6)


func test_a_broken_look_is_reported_by_its_fusion() -> void:
	var fusion := SpellFusionEffect.new()
	fusion.look = SpellFusionLook.new()
	fusion.look.ring_ms = -5.0

	assert_eq(fusion.validate().size(), 1)
