extends GutTest

# Neu: die Meteore als Bild (`syncVisuals` in MeteorShowerController.ts): Warnung als Ring in
# 0xffaa00 mit Deckkraft 0,7, Einschlag gefüllt in 0xff2200 mit 0,55.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/meteor_shower_view.tscn")


func test_warning_and_strike_get_the_colors_of_the_config() -> void:
	var view := SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	var warning := HazardZone.create_warning(1, Vector2.ZERO, 120.0, 1500.0, 200.0)
	var strike := HazardZone.create(
		2, Vector2.ZERO, 120.0, HazardZone.State.ACTIVE, 200.0, 200.0, false
	)

	view.show_zones([warning, strike] as Array[HazardZone])

	assert_eq(view.get_zone_count(), 2)
	assert_eq(view.get_zone_color(warning), Color(Color8(0xff, 0xaa, 0x00), 0.7))
	assert_eq(view.get_zone_color(strike), Color(Color8(0xff, 0x22, 0x00), 0.55))


func test_an_empty_list_clears_the_meteors() -> void:
	var view := SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	view.show_zones(
		[HazardZone.create_warning(1, Vector2.ZERO, 120.0, 1500.0, 200.0)] as Array[HazardZone]
	)

	view.show_zones([] as Array[HazardZone])

	assert_eq(view.get_zone_count(), 0)
