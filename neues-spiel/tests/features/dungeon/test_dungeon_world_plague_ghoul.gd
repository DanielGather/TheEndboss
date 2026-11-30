extends DungeonWorldTestCase

# Seuchen-Ghul (Wunsch von Daniel vom 29.11.2026): In der echten Welt bekommt er seine eigene
# Ansicht (Pixel-Art, scharf), spuckt nach seiner Abklingzeit, der Klumpen fliegt sichtbar, und wo
# er landet, liegt eine Pfütze unter Figuren und Gegnern, bis sie nach 2 s verschwindet.


func test_the_plague_ghoul_spits_a_visible_glob_that_leaves_a_puddle() -> void:
	without_waves()
	var world := build_world()
	var player := world.get_player().position
	var plague := spawn_enemy(world, "plague_ghoul", player + Vector2(420.0, 0.0))
	var enemies := world.get_enemy_views()
	play_frames(world, 1)

	var view := enemies.get_enemy_view(plague.id)
	assert_true(view is SpitterEnemyView)
	assert_eq(view.get_sprite().texture_filter, CanvasItem.TEXTURE_FILTER_PARENT_NODE)
	var slime := enemies.get_slime_view()
	var saw_glob := false
	for frame in 400:
		world.run_frame(FRAME_S)
		world.get_player_vitals().grant_invulnerability(1000.0)
		saw_glob = saw_glob or slime.get_shown_glob_count() > 0
		if slime.get_shown_puddle_count() > 0:
			break

	assert_true(saw_glob, "der Klumpen fliegt sichtbar")
	assert_eq(slime.get_shown_puddle_count(), 1)
	assert_lt(slime.get_puddle_layer().z_index, 0, "unter Figuren und Gegnern")
	for frame in 140:
		world.run_frame(FRAME_S)
	assert_eq(slime.get_shown_puddle_count(), 0, "nach 2 s weg")
