extends WarlockBossTestCase

# Zur Optik der Arkankugel gibt es keine Referenz in TheIdle (PRD Warlock-Mechaniken, Abschnitt 2):
# Die Szene zeigt, was die Domain entscheidet. Hier: eine Ansicht je Kugel, Pool statt Neuanlegen,
# Blitz beim Abschuss, Einschlag beim Treffer, Aufräumen beim Sieg und der Umriss im Debug-Overlay.
# Der Boss steht still bei (900, 506), die Kugel (Abklingzeit 1 s) fliegt im 10. Schritt los, weil
# der Zauber nicht am Freisetzungsbild hängt; die Figur steht weit weg bei (1700, 900).

var _far_player: CircleHitbox = CircleHitbox.create(Vector2(1700.0, 900.0), 18.0)


func _build_orb_boss() -> WarlockBoss:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	var visual := WarlockFixture.build_visual_config()
	visual.cast_sync_ability_to_release_frame = false
	return build_boss(gameplay, visual)


func _orbs_of(boss: WarlockBoss) -> Node2D:
	return boss.get_node("%Orbs") as Node2D


func _effects_of(boss: WarlockBoss) -> Node2D:
	return boss.get_node("%OrbEffects") as Node2D


func _visible_views(boss: WarlockBoss) -> Array[ArcaneOrbView]:
	var views: Array[ArcaneOrbView] = []
	for child in _orbs_of(boss).get_children():
		if (child as ArcaneOrbView).visible:
			views.append(child as ArcaneOrbView)
	return views


func test_there_is_no_view_before_the_first_shot() -> void:
	var boss := _build_orb_boss()

	steps(boss, 9, _far_player)

	assert_eq(_orbs_of(boss).get_child_count(), 0)


func test_a_shot_shows_one_view_at_the_place_and_angle_of_the_orb() -> void:
	var boss := _build_orb_boss()

	steps(boss, 10, _far_player)

	var views := _visible_views(boss)
	var orb := boss.get_state().get_attacks().orbs.get_orbs()[0]
	assert_eq(views.size(), 1)
	assert_eq(views[0].position, orb.position)
	assert_almost_eq(views[0].rotation, orb.get_rotation_rad(), 0.0001)
	assert_eq(views[0].get_orb_id(), orb.id)


func test_the_view_follows_the_orb() -> void:
	var boss := _build_orb_boss()
	steps(boss, 10, _far_player)
	var before := _visible_views(boss)[0].position

	steps(boss, 1, _far_player)

	assert_ne(_visible_views(boss)[0].position, before)
	assert_eq(
		_visible_views(boss)[0].position, boss.get_state().get_attacks().orbs.get_orbs()[0].position
	)


func test_the_muzzle_flash_appears_at_the_shot() -> void:
	var boss := _build_orb_boss()

	steps(boss, 10, _far_player)

	assert_eq(_effects_of(boss).get_child_count(), 1)
	assert_eq((_effects_of(boss).get_child(0) as Node2D).position, WarlockBossTestCase.START)


func test_a_view_goes_back_to_the_pool_and_is_reused_for_the_next_orb() -> void:
	# Die Reichweite ist 50: Die Kugel (38 im ersten, 76 im zweiten Schritt) ist nach zwei Schritten
	# weg; der zweite Schuss kommt 10 Schritte nach dem ersten und nimmt dieselbe Ansicht.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 1.0
	gameplay.arcane_orb.max_range_px = 50.0
	var visual := WarlockFixture.build_visual_config()
	visual.cast_sync_ability_to_release_frame = false
	var boss := build_boss(gameplay, visual)
	steps(boss, 10, _far_player)
	var first_view := _visible_views(boss)[0]

	steps(boss, 1, _far_player)
	assert_eq(_visible_views(boss).size(), 0, "Die Kugel ist weg, die Ansicht versteckt")

	steps(boss, 9, _far_player)

	assert_eq(_orbs_of(boss).get_child_count(), 1, "keine zweite Ansicht angelegt")
	assert_same(_visible_views(boss)[0], first_view)


func test_a_hit_plays_the_impact_at_the_place_of_the_hit() -> void:
	var boss := _build_orb_boss()
	var player := CircleHitbox.create(Vector2(1100.0, 506.0), 18.0)
	steps(boss, 10, player)
	for effect in _effects_of(boss).get_children():
		effect.free()

	steps(boss, 4, player)

	assert_eq(_effects_of(boss).get_child_count(), 1)
	assert_almost_eq((_effects_of(boss).get_child(0) as Node2D).position.x, 1090.0, 0.001)


func test_the_defeat_hides_every_orb_view() -> void:
	var boss := _build_orb_boss()
	steps(boss, 10, _far_player)
	assert_eq(_visible_views(boss).size(), 1)

	boss.take_damage(1000.0)

	assert_eq(_visible_views(boss).size(), 0)


func test_the_debug_overlay_outlines_every_orb_with_its_hit_radius() -> void:
	var boss := _build_orb_boss()
	steps(boss, 10, _far_player)
	var overlay := boss.get_node("%DebugOverlay") as WarlockDebugOverlay
	overlay.show_shapes(boss.get_state(), _far_player)

	var outlines := overlay.build_outlines()

	# Boss, Figur und eine Kugel.
	assert_eq(outlines.size(), 3)
	var orb := boss.get_state().get_attacks().orbs.get_orbs()[0]
	for point in outlines[2].points:
		assert_almost_eq(
			point.distance_to(orb.position), boss.gameplay_config.arcane_orb.hitbox_radius_px, 0.01
		)


func test_the_layers_lie_body_wall_beams_orbs_effects_bar_overlay() -> void:
	var boss := _build_orb_boss()
	var wall := boss.get_node("%SweepWall")
	var beams := boss.get_node("%RotatingBeams")

	assert_lt(body_of(boss).get_index(), wall.get_index())
	assert_lt(wall.get_index(), beams.get_index())
	assert_lt(beams.get_index(), _orbs_of(boss).get_index())
	assert_lt(_orbs_of(boss).get_index(), _effects_of(boss).get_index())
	assert_lt(_effects_of(boss).get_index(), bar_of(boss).get_index())
	assert_lt(bar_of(boss).get_index(), overlay_of(boss).get_index())
