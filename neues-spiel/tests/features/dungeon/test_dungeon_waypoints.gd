extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 10.1, Etappe A7): Die Wegmarken in der echten Welt.
# Erreicht der Lauf Level 10, kommt vor dem Level-up des Levels erst die Zeitlupe, dann das Fenster
# mit den Optionen (ohne Ablehnen); nach der Wahl folgt das Level-up. Springt der Lauf über mehrere
# Wegmarken, kommt jede vor dem Level-up ihres Levels. Eine gewählte Option wirkt wie eine Karte.

const VERSATILITY: String = "waypoint_versatility"
const STAFF: String = "staff-waypoints"


## Die Welt bekommt die echten Wegmarken (die Fixture hat keine).
func build_content() -> DungeonContent:
	var content := super.build_content()
	content.waypoints = game_content.dungeon.waypoints
	return content


func _leveling(world: DungeonWorld) -> RunLeveling:
	return world.get_run().get_leveling()


func _waypoints(world: DungeonWorld) -> DungeonWaypoints:
	return world._level_ups.get_waypoints()


## Wählt die Level-ups (je die erste Karte), bis eine Wegmarke offen ist oder nichts mehr wartet.
## Gibt zurück, ob eine Wegmarke offen ist.
func _choose_until_waypoint(world: DungeonWorld) -> bool:
	for _step in 100:
		if _waypoints(world).is_open():
			return true
		var offered := world.get_offered_choices()
		if offered.is_empty():
			return false
		world.choose_upgrade(offered[0].id)
	return false


## Spielt Frames, bis das Fenster der Wegmarke die Wahl zeigt.
func _finish_slow_motion(world: DungeonWorld) -> void:
	for _frame in 200:
		if _waypoints(world).is_choosing():
			return
		world.run_frame(FRAME_S)


func _gain_levels(world: DungeonWorld, count: int) -> void:
	_leveling(world).add_start_level_ups(count)
	world._level_ups.offer_next()


func test_the_waypoint_of_level_10_comes_before_its_level_up() -> void:
	var world := build_world()
	_gain_levels(world, 9)

	assert_true(_choose_until_waypoint(world), "die Wegmarke öffnet sich")
	assert_eq(_leveling(world).get_offered_level(), 9, "das Level-up von 10 wartet noch")
	assert_true(world.get_offered_choices().is_empty(), "kein Level-up zugleich")

	_finish_slow_motion(world)
	var overlay := world.get_node("%WaypointOverlay") as WaypointOverlay
	assert_true(overlay.visible, "das Fenster ist offen")
	assert_eq(overlay.get_cards().size(), _waypoints(world).get_choices().size())

	world._level_ups.get_waypoints().choose(_waypoints(world).get_choices()[0].id)

	assert_false(_waypoints(world).is_open())
	assert_false(overlay.visible)
	assert_false(world.get_offered_choices().is_empty(), "danach das Level-up von 10")
	assert_eq(_leveling(world).get_offered_level(), 10)


func test_the_slow_motion_runs_the_world_slower_before_the_window_stops_it() -> void:
	var world := build_world()
	_gain_levels(world, 9)
	_choose_until_waypoint(world)

	assert_false(_waypoints(world).is_choosing(), "erst die Zeitlupe")
	assert_false(world._level_ups.is_waiting(), "die Welt läuft weiter")
	var before := world.get_run().get_elapsed_seconds()
	world.run_frame(FRAME_S)
	var slowed := world.get_run().get_elapsed_seconds() - before

	var waypoints := game_content.dungeon.waypoints
	assert_almost_eq(slowed, FRAME_S * waypoints.slow_motion_scale, 0.0001)
	_finish_slow_motion(world)
	assert_true(world._level_ups.is_waiting(), "dann hält das Fenster die Welt an")


func test_crossing_two_waypoints_at_once_offers_both_in_order() -> void:
	var world := build_world()
	_gain_levels(world, 21)
	var opened_at: Array[int] = []

	while _choose_until_waypoint(world):
		opened_at.append(_leveling(world).get_offered_level() + 1)
		_finish_slow_motion(world)
		_waypoints(world).choose(_waypoints(world).get_choices()[0].id)

	assert_eq(opened_at, [10, 20] as Array[int])
	assert_eq(_leveling(world).get_level(), 22)


func test_the_window_has_no_decline_and_a_wrong_id_changes_nothing() -> void:
	var world := build_world()
	_gain_levels(world, 9)
	_choose_until_waypoint(world)
	_finish_slow_motion(world)

	_waypoints(world).choose("not_offered")

	assert_true(_waypoints(world).is_choosing(), "die Wegmarke bleibt offen")


func test_versatility_works_like_a_card_on_the_start_spell_and_the_wave() -> void:
	var world := build_world()
	world._apply_chosen_option(world._content.abilities.get_upgrade("fire_wave"))
	var versatility := game_content.dungeon.waypoints.filler

	world._apply_chosen_option(versatility)

	var start_id := _leveling(world).get_upgrades().build.get_start_ability_id()
	assert_has(world._applicable_effects(start_id), versatility.effect)
	assert_has(world._applicable_effects(DungeonAbility.Id.FIREWAVE), versatility.effect)
	assert_false(
		_leveling(world).get_chosen_upgrade_ids().has(VERSATILITY), "sie zählt nicht als Karte"
	)
	assert_true(_leveling(world).get_upgrades().waypoints.has_picked(VERSATILITY))


## Öffnet die Wegmarke von Level 10 und legt `option_id` als einzige Wahl ins Fenster.
func _open_with(world: DungeonWorld, option_id: String) -> WaypointOption:
	var option: WaypointOption = null
	for candidate in game_content.dungeon.waypoints.get_all_options():
		if candidate.id == option_id:
			option = candidate
	assert_true(_waypoints(world).open_due(10), "die Wegmarke von Level 10 öffnet sich")
	_finish_slow_motion(world)
	_waypoints(world)._choices.assign([option] as Array[AbilityUpgradeOption])
	return option


func _ids(options: Array[AbilityUpgradeOption]) -> Array[String]:
	var ids: Array[String] = []
	for option in options:
		ids.append(option.id)
	return ids


func _apply(world: DungeonWorld, upgrade_id: String, times: int = 1) -> void:
	for _pick in times:
		world._apply_chosen_option(world._content.abilities.get_upgrade(upgrade_id))


func test_the_sacrifice_asks_twice_in_the_same_window() -> void:
	var world := build_world()
	_apply(world, "glowing_power")
	_apply(world, "swift_feet", 2)
	var overlay := world.get_node("%WaypointOverlay") as WaypointOverlay
	_open_with(world, "pact_sacrifice")

	_waypoints(world).choose("pact_sacrifice")
	assert_has(_ids(_waypoints(world).get_choices()), "swift_feet", "erst: was wird geopfert")
	assert_eq(overlay.get_prompt(), game_content.dungeon.waypoints.sacrifice_prompt_text)

	_waypoints(world).choose("swift_feet")
	assert_eq(_ids(_waypoints(world).get_choices()), ["glowing_power_legendary"] as Array[String])
	assert_eq(overlay.get_prompt(), game_content.dungeon.waypoints.raise_prompt_text)

	_waypoints(world).choose("glowing_power_legendary")
	var state := _leveling(world).get_upgrades()
	assert_false(_waypoints(world).is_open())
	assert_eq(state.get_stacks("swift_feet"), 0, "die geopferte Karte ist weg")
	assert_eq(state.get_stacks("glowing_power_legendary"), 1)
	assert_true(state.waypoints.has_picked("pact_sacrifice"))


func test_the_forced_fusion_fuses_two_abilities_below_stage_five() -> void:
	var world := build_world()
	_apply(world, "fire_wave")
	_apply(world, "flame_cloak")
	_open_with(world, "pact_forced_fusion")

	_waypoints(world).choose("pact_forced_fusion")
	assert_eq(_ids(_waypoints(world).get_choices()), ["firestorm"] as Array[String])
	_waypoints(world).choose("firestorm")

	var state := _leveling(world).get_upgrades()
	assert_false(_waypoints(world).is_open())
	assert_eq(state.get_stacks("firestorm"), 1)
	assert_true(state.is_replaced("fire_wave"), "die Verschmelzung ersetzt wie sonst")


func test_the_crowning_raises_the_master_card_at_once() -> void:
	var world := build_world()
	var context := WaypointContext.new()
	context.crowning_option_id = "fireball_shard_rain"
	_waypoints(world).set_context(context)
	_open_with(world, "pact_crowning")

	_waypoints(world).choose("pact_crowning")

	assert_false(_waypoints(world).is_open(), "kein zweiter Schritt")
	assert_eq(_leveling(world).get_upgrades().get_stacks("fireball_shard_rain"), 2)


func test_the_life_pact_halves_the_healing_of_the_player() -> void:
	var world := build_world()
	_open_with(world, "pact_life")

	_waypoints(world).choose("pact_life")

	assert_almost_eq(world._vitals.healing_factor, 0.5, 0.0001)


func _option(option_id: String) -> WaypointOption:
	for candidate in game_content.dungeon.waypoints.get_all_options():
		if candidate.id == option_id:
			return candidate
	return null


func test_versatility_changes_the_real_damage_and_cooldown_of_the_start_spell() -> void:
	var world := build_world()
	var before := world._compute_spell_stats()

	world._apply_chosen_option(game_content.dungeon.waypoints.filler)
	world._refresh_stats()
	var after := world._compute_spell_stats()

	assert_gt(after.damage_per_hit, before.damage_per_hit, "mehr Schaden")
	assert_lt(after.cooldown_ms, before.cooldown_ms, "kürzere Abklingzeit")


func test_the_avatar_leaves_the_start_spell_alone_and_reaches_the_wave() -> void:
	var world := build_world()
	_apply(world, "fire_wave")
	var before := world._compute_spell_stats()
	var avatar := _option("keystone_avatar")

	world._apply_chosen_option(avatar)
	world._refresh_stats()
	var after := world._compute_spell_stats()

	var start_id := _leveling(world).get_upgrades().build.get_start_ability_id()
	assert_almost_eq(after.damage_per_hit, before.damage_per_hit, 0.0001, "nicht der Start-Zauber")
	assert_does_not_have(world._applicable_effects(start_id), avatar.effect)
	assert_has(world._applicable_effects(DungeonAbility.Id.FIREWAVE), avatar.effect)


func test_the_storm_archer_gives_shots_only_to_projectiles() -> void:
	var world := build_world()
	_apply(world, "fire_wave")
	var before := world._compute_spell_stats()
	var archer := _option("path_storm_archer")

	world._apply_chosen_option(archer)
	world._refresh_stats()
	var after := world._compute_spell_stats()

	assert_gt(after.projectiles.size(), before.projectiles.size(), "der Feuerball wirft mehr")
	assert_does_not_have(world._applicable_effects(DungeonAbility.Id.FIREWAVE), archer.effect)


func _cloak_radius(world: DungeonWorld) -> float:
	return world._unlocked._compute_flame_cloak(world._make_ability_frame()).radius_px


func test_the_guardian_doubles_the_cloak_while_standing_and_not_while_moving() -> void:
	var world := build_world()
	_apply(world, "flame_cloak")
	world._apply_chosen_option(_option("path_guardian"))
	world._refresh_stats()
	var moving_radius := _cloak_radius(world)

	for _frame in 30:
		world.run_frame(FRAME_S)
	assert_almost_eq(_cloak_radius(world), moving_radius * 2.0, 0.001, "im Stand doppelt")

	world._player.position += Vector2(40.0, 0.0)
	world.run_frame(FRAME_S)
	assert_almost_eq(_cloak_radius(world), moving_radius, 0.001, "bewegt: wieder normal")


## Kettenblitz als Start-Zauber (Fertigkeits-Rune im Stab, wie `test_dungeon_reactions.gd`).
func _start_with_chain_lightning() -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_CHAIN_LIGHTNING, no_supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_storm_heart_reaches_the_chain_of_the_caster() -> void:
	_start_with_chain_lightning()
	var world := build_world()
	var config := world._content.abilities.chain_lightning

	world._apply_chosen_option(_option("keystone_storm_heart"))
	var shape := world._compute_spell_stats().chain_shape

	assert_eq(shape.get_jump_count(config), 40)
	assert_almost_eq(shape.get_jump_factor(config), 0.85, 0.0001)


func test_the_spell_bond_offers_the_other_spells_and_binds_the_chosen_one() -> void:
	var world := build_world()
	var context := WaypointContext.new()
	context.bond_spell_ids = [DungeonAbility.Id.CHAIN_LIGHTNING] as Array[DungeonAbility.Id]
	_waypoints(world).set_context(context)
	_open_with(world, "keystone_spell_bond")

	_waypoints(world).choose("keystone_spell_bond")
	var cards := _waypoints(world).get_choices()
	assert_eq(cards.size(), 1, "eine Karte je übriger Fertigkeits-Rune")
	_waypoints(world).choose(cards[0].id)

	var state := _leveling(world).get_upgrades()
	assert_false(_waypoints(world).is_open())
	assert_eq(
		state.waypoints.bond_ability_ids,
		[DungeonAbility.Id.CHAIN_LIGHTNING] as Array[DungeonAbility.Id]
	)
	assert_eq(state.build.get_element_count(), 2, "Feuer und Blitz für die Reaktionen")
	assert_eq(state.get_chosen_ids(), [] as Array[String], "keine Karte des Laufs")


## Spielt den Caster der Welt Bild für Bild und sammelt die Treffer dieser Quelle.
func _bond_hits(
	world: DungeonWorld, targets: Array[TargetCandidate], frames: int, source: StringName
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		world._caster.cast(
			FRAME_S * 1000.0, targets, world._ability_character_stats, world._vitals, false
		)
		for hit in world._caster.advance(FRAME_S * 1000.0, targets, world._config.world_size, true):
			if hit.source_ability_id == source:
				hits.append(hit)
	return hits


func test_a_bound_spell_casts_by_itself_on_its_cooldown() -> void:
	var world := build_world()
	var state := _leveling(world).get_upgrades()
	state.waypoints.bond(DungeonAbility.Id.CHAIN_LIGHTNING, state.build)
	var near := world.get_player().position + Vector2(80.0, 0.0)
	var targets := [TargetCandidate.create("bond-target", near, 20.0)] as Array[TargetCandidate]
	var source := AbilityHit.SOURCE_CHAIN_LIGHTNING

	assert_eq(_bond_hits(world, [] as Array[TargetCandidate], 60, source).size(), 0, "ohne Gegner")
	var hits := _bond_hits(world, targets, 300, source)

	assert_gt(hits.size(), 1, "der Kettenblitz zaubert mehrmals von selbst")
