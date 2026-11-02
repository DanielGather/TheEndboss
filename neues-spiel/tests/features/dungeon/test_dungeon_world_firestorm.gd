extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 9 und 17.14/15): Der Feuersturm in der Welt. Sind Feuerwelle und
# Flammenmantel auf Stufe 5, kommt beim nächsten Level-up garantiert die Verschmelzung; nach der
# Wahl ersetzt der Feuersturm beide (ein Fähigkeitsplatz), brennt dauernd, macht Gegner im Wirbel
# anfälliger und saugt getroffene beim Zurückziehen zur Figur. Der Feuerball ist abgeschaltet,
# damit nur die Verschmelzung trifft.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func _choose(world: DungeonWorld, option_id: String, times: int = 1) -> void:
	for pick in times:
		world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
		world.choose_upgrade(option_id)


func _fused_world() -> DungeonWorld:
	var world := build_world()
	_choose(world, "fire_wave", 5)
	_choose(world, "flame_cloak", 5)
	_choose(world, "firestorm")
	return world


func test_the_fusion_is_guaranteed_on_the_next_level_up_once_both_are_on_stage_five() -> void:
	var world := build_world()
	_choose(world, "fire_wave", 5)
	_choose(world, "flame_cloak", 4)
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	var before_ids: Array[String] = []
	for option in world.get_offered_choices():
		before_ids.append(option.id)
	assert_false(before_ids.has("firestorm"), "Mantel erst auf Stufe 4")
	world.choose_upgrade("flame_cloak")

	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())

	assert_eq(world.get_offered_choices()[0].id, "firestorm")
	assert_eq(world.get_offered_choices()[0].rarity, UpgradeRarity.Rarity.FUSION)


func test_the_fusion_replaces_the_wave_and_the_cloak_with_one_ability() -> void:
	var world := _fused_world()

	assert_true(world.is_ability_unlocked(DungeonAbility.Id.FIRESTORM))
	assert_false(world.is_ability_unlocked(DungeonAbility.Id.FIREWAVE))
	assert_false(world.is_ability_unlocked(DungeonAbility.Id.FLAME_CLOAK))
	assert_eq(world.get_run().get_leveling().get_upgrades().get_active_ability_count(), 2)


func test_the_replaced_abilities_leave_the_ability_list_and_the_upgrade_bar() -> void:
	var world := _fused_world()
	world._refresh_ability_list()

	var infos: Array[AbilityListEntry] = (
		(world.get_node("%AbilityList") as AbilityListBar).get_entries()
	)
	var ability_ids: Array[DungeonAbility.Id] = []
	for entry in infos:
		ability_ids.append(entry.get_info().ability_id)
	assert_eq(ability_ids, [DungeonAbility.Id.FIREBALL, DungeonAbility.Id.FIRESTORM])
	var bar_icons: Array[String] = []
	for entry in (world.get_node("%UpgradeBar") as UpgradeBar).get_entries():
		bar_icons.append(entry.get_icon_text())
	assert_eq(bar_icons, ["F"], "nur der Feuersturm; Welle und Mantel sind ersetzt")


func test_the_swirl_burns_enemies_in_its_radius_and_leaves_the_others() -> void:
	var world := _fused_world()
	var inside := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	inside.position = world.get_player().position + Vector2(100.0, 0.0)
	inside.hp = 1000000.0
	var outside := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	outside.position = world.get_player().position + Vector2(1500.0, 0.0)
	outside.hp = 1000000.0

	world.run_frame(FRAME_S)

	assert_lt(inside.hp, 1000000.0)
	assert_eq(outside.hp, 1000000.0)


func test_enemies_in_the_swirl_take_more_damage_from_everything() -> void:
	var world := _fused_world()
	var inside := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	inside.position = world.get_player().position + Vector2(100.0, 0.0)
	world.run_frame(FRAME_S)
	var outside := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	outside.position = world.get_player().position + Vector2(1500.0, 0.0)
	inside.hp = 1000000.0
	outside.hp = 1000000.0
	inside.position = world.get_player().position + Vector2(100.0, 0.0)

	world._apply_hits(
		(
			[AbilityHit.create(str(inside.id), 100.0), AbilityHit.create(str(outside.id), 100.0)]
			as Array[AbilityHit]
		)
	)

	assert_almost_eq(1000000.0 - outside.hp, 100.0, 0.001)
	assert_almost_eq(1000000.0 - inside.hp, 115.0, 0.001, "plus 15 % im Wirbel")


func test_the_pulse_pulls_hit_enemies_toward_the_figure() -> void:
	var world := _fused_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	enemy.hp = 1000000.0
	enemy.position = world.get_player().position + Vector2(300.0, 0.0)
	var start_distance := enemy.position.distance_to(world.get_player().position)

	for frame in 70:
		world.run_frame(FRAME_S)

	assert_lt(enemy.position.distance_to(world.get_player().position), start_distance)


func test_the_view_shows_the_ring_and_asks_the_screen_to_shake_at_the_peak() -> void:
	var world := _fused_world()
	var view := world.get_node("%Firestorm") as FirestormView
	watch_signals(view)

	for frame in 40:
		world.run_frame(FRAME_S)

	assert_true(view.visible)
	assert_gt(view.get_drawn_radius(), 0.0)
	assert_signal_emitted(view, "shake_requested")


func test_the_view_works_without_a_ring_texture() -> void:
	var view := world_scene_view()

	assert_null(view.config.visuals.ring_texture, "ohne Grafik wird der Ring gezeichnet")
	view.show_storm(Vector2.ZERO, 140.0, 1.0, 16.0, false)

	assert_eq(view.get_drawn_radius(), 140.0)


func world_scene_view() -> FirestormView:
	var view := (
		load("res://src/features/dungeon/abilities/firestorm_view.tscn").instantiate()
		as FirestormView
	)
	return add_child_autofree(view) as FirestormView


func test_the_camera_shakes_at_the_peak_of_the_pulse_and_comes_back_to_rest() -> void:
	var world := _fused_world()
	var camera := world.get_node("%Camera") as Camera2D

	(world.get_node("%Firestorm") as FirestormView).shake_requested.emit(5.0, 50.0)
	await get_tree().create_timer(0.2, true, false, true).timeout

	assert_eq(camera.offset, Vector2.ZERO)
