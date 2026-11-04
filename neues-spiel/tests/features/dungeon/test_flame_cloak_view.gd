extends GutTest

# Neu: die Aura des Flammenmantels (FlameCloakController.ts): unsichtbar bis zum ersten Zeigen,
# Feuerfarbe mit Deckkraft 0,08 (Ring, Flammen und Glut darüber), unter der Figur (z_index -1).

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/flame_cloak_view.tscn")


func test_the_aura_is_hidden_until_shown_and_lies_below_the_figure() -> void:
	var view := SCENE.instantiate() as FlameCloakView
	add_child_autofree(view)

	assert_false(view.visible)
	assert_eq(view.z_index, -1)


func test_showing_places_it_with_its_radius_and_fill_color() -> void:
	var view := SCENE.instantiate() as FlameCloakView
	add_child_autofree(view)

	view.show_aura(Vector2(10.0, 20.0), 200.0)

	assert_true(view.visible)
	assert_eq(view.position, Vector2(10.0, 20.0))
	assert_eq(view.get_radius(), 200.0)
	assert_eq(view.get_fill_color(), Color(Color("ff7a2a"), 0.08))
