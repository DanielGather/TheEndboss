extends DungeonWorldTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Blink im Dungeon wie im Boss-Kampf. Die Action `blink`
# springt in die gehaltene Richtung um die Sprungweite der `BlinkConfig`, startet die Abklingzeit
# (mit der Abklingzeit-Verringerung der Endwerte) und macht die Figur kurz unverwundbar. Ohne
# Richtung, in der Abklingzeit und vor dem Lauf geschieht nichts.


func after_each() -> void:
	Input.action_release(&"move_right")
	Input.action_release(&"move_up")
	super.after_each()


func _start_with_forge_effect(effect_id: String) -> void:
	var entries: Array[GridItemEntry] = [
		GridItemEntry.create("crafted-0", "copper_gloves", 0, 0, 0)
	]
	var qualities: Dictionary[String, int] = {"crafted-0": ItemQuality.Tier.ARTWORK}
	var assigned: Dictionary[String, String] = {"crafted-0": effect_id}
	var save := SaveData.create_new(game_content)
	save = save.with_active_grid(entries)
	save = save.with_storage_grid([] as Array[GridItemEntry])
	start_game_with(save.with_quality_data(qualities, assigned, save.quality_pity))


func test_blink_jumps_by_the_distance_in_the_held_direction() -> void:
	var world := build_world()
	var start := world.get_player().position
	Input.action_press(&"move_right")

	world._try_blink()

	assert_eq(world.get_player().position, start + Vector2(config.blink.distance, 0.0))
	assert_true(world.get_player_vitals().is_invulnerable(), "kurz unverwundbar")


func test_without_a_held_direction_nothing_happens_and_no_cooldown_starts() -> void:
	var world := build_world()
	var start := world.get_player().position

	world._try_blink()

	assert_eq(world.get_player().position, start)
	assert_true(world._blink.ability.is_ready())


func test_blink_waits_for_its_cooldown() -> void:
	var world := build_world()
	Input.action_press(&"move_up")
	world._try_blink()
	var after_first := world.get_player().position
	Input.action_release(&"move_up")
	Input.action_press(&"move_right")

	world._try_blink()

	assert_eq(world.get_player().position, after_first, "noch in der Abklingzeit")
	assert_false(world._blink.ability.is_ready())


func test_the_cooldown_runs_down_with_the_frames() -> void:
	var world := build_world()
	Input.action_press(&"move_right")
	world._try_blink()
	var remaining_before := world._blink.ability.cooldown.get_remaining_ms()

	world.run_frame(FRAME_S)

	assert_lt(world._blink.ability.cooldown.get_remaining_ms(), remaining_before)


func test_before_the_run_starts_there_is_no_blink() -> void:
	var world := build_world(true, false)
	var start := world.get_player().position
	Input.action_press(&"move_right")

	world._try_blink()

	assert_eq(world.get_player().position, start)


func test_blink_never_leaves_the_world() -> void:
	var world := build_world()
	world.get_player().position = Vector2(config.world_size.x - 30.0, 500.0)
	Input.action_press(&"move_right")

	world._try_blink()

	var radius := world.get_player().get_hitbox().radius
	assert_almost_eq(world.get_player().position.x, config.world_size.x - radius, 0.001)


func test_a_blink_with_phase_ember_leaves_a_burning_trail_in_the_dungeon() -> void:
	_start_with_forge_effect("phase_ember")
	var world := build_world()
	var start := world.get_player().position
	Input.action_press(&"move_right")

	world._try_blink()

	var trails := world._behaviors.actives._phase.get_trails()
	assert_eq(trails.size(), 1)
	assert_eq(trails[0].start, start)
	assert_eq(trails[0].end, world.get_player().position)


func test_after_a_blink_the_mirror_image_fires_the_volley_again_in_the_dungeon() -> void:
	_start_with_forge_effect("mirror_image")
	var world := build_world()
	var fireball := world.get_fireball()
	Input.action_press(&"move_right")
	world._try_blink()
	var stats := world._compute_spell_stats()

	world._caster.launch_volley(stats, world.get_player().position, Vector2(2500.0, 300.0))

	assert_eq(fireball.get_projectiles().size(), stats.projectiles.size() * 2, "Figur und Abbild")


func test_without_a_blink_the_mirror_image_does_not_fire() -> void:
	_start_with_forge_effect("mirror_image")
	var world := build_world()
	var stats := world._compute_spell_stats()

	world._caster.launch_volley(stats, world.get_player().position, Vector2(2500.0, 300.0))

	assert_eq(world.get_fireball().get_projectiles().size(), stats.projectiles.size())


func test_the_blink_slot_sits_at_the_end_of_the_ability_list_and_shows_the_cooldown() -> void:
	var world := build_world()
	var blink_bar := world.get_node("%BlinkBar") as AbilityBar
	var slot := blink_bar.find_slot(AbilityBarSlotDef.Ability.BLINK)
	Input.action_press(&"move_right")

	world._try_blink()
	world.run_frame(FRAME_S)

	var row := blink_bar.get_parent()
	assert_same(row.get_child(row.get_child_count() - 1), blink_bar, "hinter den Fähigkeiten")
	assert_true(slot.get_node("%CooldownOverlay").visible, "klingt ab")
	assert_eq((slot.get_node("%CooldownLabel") as Label).text, "5", "5 s Abklingzeit")
