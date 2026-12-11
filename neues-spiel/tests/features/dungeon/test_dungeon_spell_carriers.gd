extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 9.4, Etappe A4): Die TrÃ¤ger der Entwicklungen in der
# echten Welt, Ã¼ber den `DungeonSpellcaster`: Feuerkranz wirft mit jedem Wurf mit, die Leiterbahn
# springt aus einem Getroffenen, der stirbt, auf einen Gegner, den die Kette selbst nicht erreicht.

const STAFF: String = "staff-carriers"
const MAX_FRAMES: int = 240


func before_each() -> void:
	super.before_each()
	without_waves()


## Startet mit diesem Start-Zauber (Fertigkeits-Rune im Stab) ohne StÃ¼tzrunen.
func _start_with(main: StringName) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(main, no_supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func _choose(world: DungeonWorld, option_id: String) -> void:
	var option := world._content.abilities.get_upgrade(option_id)
	world.get_run().get_leveling().get_upgrades().apply(option)


func test_the_fire_ring_throws_with_every_own_throw() -> void:
	var world := build_world()
	_choose(world, "fireball_fire_ring")
	spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(300.0, 0.0))
	var most_carriers := 0

	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		var carriers := world._fireball.get_shots().get_flights().filter(
			func(flight: FireballFlight) -> bool: return flight.is_carrier
		)
		most_carriers = maxi(most_carriers, carriers.size())

	assert_eq(most_carriers, 2, "zwei Glutkugeln werfen je einen Feuerball")


func test_the_conductor_strikes_from_a_dying_target_to_one_the_chain_cannot_reach() -> void:
	_start_with(AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var world := build_world()
	_choose(world, "chain_conductor")
	var player := world.get_player().position
	var victim := spawn_enemy(world, "skeleton_melee", player + Vector2(150.0, 0.0))
	victim.hp = 0.01
	var jump_radius := world._content.abilities.chain_lightning.jump_radius_px
	var beyond := spawn_enemy(
		world, "skeleton_melee", victim.position + Vector2(jump_radius + 60.0, 0.0)
	)
	var full_hp := beyond.hp
	var frame := 0
	while frame < MAX_FRAMES and not victim.is_dying():
		world.run_frame(FRAME_S)
		frame += 1
	assert_true(victim.is_dying(), "die Kette trifft und tÃ¶tet das erste Ziel")
	assert_eq(beyond.hp, full_hp, "die Kette selbst springt nicht so weit")

	# Wenige Bilder nach dem Tod, lange vor dem nÃ¤chsten eigenen Wurf.
	play_frames(world, 5)

	assert_lt(beyond.hp, full_hp)


func test_frost_lance_mirrors_throw_with_every_lance() -> void:
	_start_with(AbilityHit.SOURCE_FROST_LANCE)
	var world := build_world()
	_choose(world, "lance_ice_mirror")
	spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(300.0, 0.0))
	var most_carriers := 0

	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		var carriers := world._fireball.get_shots().get_flights().filter(
			func(flight: FireballFlight) -> bool: return flight.is_carrier
		)
		most_carriers = maxi(most_carriers, carriers.size())

	assert_gt(most_carriers, 0, "der Eisspiegel wirft mit")


func test_cold_store_holds_lances_back_and_throws_them_in_its_beat() -> void:
	_start_with(AbilityHit.SOURCE_FROST_LANCE)
	var world := build_world()
	_choose(world, "lance_cold_store")
	var enemy := spawn_enemy(
		world, "skeleton_melee", world.get_player().position + Vector2(300.0, 0.0)
	)
	enemy.hp = 1.0e9
	var interval_frames := ceili(4000.0 / (FRAME_S * 1000.0))
	var most_stored := 0
	var most_flying := 0

	for _frame in interval_frames + 30:
		world.run_frame(FRAME_S)
		most_stored = maxi(most_stored, world._caster._carriers.fireball.get_stored_count())
		most_flying = maxi(most_flying, world._fireball.get_shots().get_flights().size())

	assert_gt(most_stored, 1, "WÃ¼rfe werden gesammelt")
	assert_gt(most_flying, 1, "und fliegen gemeinsam")


func test_pulse_rain_pulses_at_a_group_the_own_pulse_cannot_reach() -> void:
	_start_with(AbilityHit.SOURCE_PULSE)
	var world := build_world()
	_choose(world, "pulse_pulse_rain")
	var radius := world._content.abilities.pulse.base_radius_px
	var far_away := world.get_player().position + Vector2(radius + 150.0, 0.0)
	var group := spawn_enemy(world, "skeleton_melee", far_away)
	group.hp = 1.0e9
	var full_hp := group.hp

	for _frame in MAX_FRAMES:
		group.position = far_away
		world.run_frame(FRAME_S)

	assert_lt(group.hp, full_hp, "der Träger an der Gruppe trifft")


func test_the_mine_carpet_lays_a_whole_line_at_once() -> void:
	_start_with(AbilityHit.SOURCE_RUNE_MINE)
	var world := build_world()
	_choose(world, "mine_carpet")
	var far_away := world.get_player().position + Vector2(2000.0, 0.0)
	var enemy := spawn_enemy(world, "skeleton_melee", far_away)
	enemy.hp = 1.0e9
	var mines := world._caster.spell as RuneMineStartSpell
	var most_mines := 0
	var cooldown_frames := ceili(world._content.abilities.rune_mine.base_cooldown_ms / 16.0)

	for _frame in cooldown_frames * 6:
		enemy.position = far_away
		world.run_frame(FRAME_S)
		most_mines = maxi(most_mines, mines.get_mines().size())

	assert_eq(most_mines % 4, 0, "immer ganze Linien")
	assert_gt(most_mines, 0)


func test_glow_towers_burn_beside_the_own_beam() -> void:
	_start_with(AbilityHit.SOURCE_EMBER_BEAM)
	var world := build_world()
	_choose(world, "beam_glow_tower")
	var near := world.get_player().position + Vector2(150.0, 0.0)
	var enemy := spawn_enemy(world, "skeleton_melee", near)
	enemy.hp = 1.0e9

	for _frame in 30:
		enemy.position = near
		world.run_frame(FRAME_S)

	assert_eq(world._caster._carriers.beam.get_towers().size(), 1)
	assert_true(world._caster._carriers.beam.get_towers()[0].beam.is_burning())


func test_heat_bursts_switch_the_beam_off_in_the_pause() -> void:
	_start_with(AbilityHit.SOURCE_EMBER_BEAM)
	var world := build_world()
	_choose(world, "beam_heat_bursts")
	var near := world.get_player().position + Vector2(150.0, 0.0)
	var enemy := spawn_enemy(world, "skeleton_melee", near)
	enemy.hp = 1.0e9
	var beam := world._caster.spell as EmberBeamStartSpell
	var was_off := false
	var hot_again := false

	for _frame in 120:
		enemy.position = near
		world.run_frame(FRAME_S)
		was_off = was_off or not beam.is_burning()
		hot_again = hot_again or (was_off and beam.get_heat_fraction() >= 1.0)

	assert_true(was_off, "Pause")
	assert_true(hot_again, "neuer Stoß mit voller Hitze")


func test_a_spirit_hort_rises_beside_the_figure() -> void:
	_start_with(AbilityHit.SOURCE_EMBER_SPIRITS)
	var world := build_world()
	_choose(world, "spirits_hort")

	world.run_frame(FRAME_S)

	assert_eq(world._caster._carriers.spirits.get_horts().size(), 1)


func test_a_corpse_rune_lies_where_an_enemy_died_on_a_mine() -> void:
	_start_with(AbilityHit.SOURCE_RUNE_MINE)
	var world := build_world()
	_choose(world, "mine_corpse_rune")
	var mines := world._caster.spell as RuneMineStartSpell
	var far := world.get_player().position + Vector2(3000.0, 0.0)
	var anchor := spawn_enemy(world, "skeleton_melee", far)
	anchor.hp = 1.0e9
	for _frame in 400:
		anchor.position = far
		world.run_frame(FRAME_S)
		if not mines.get_mines().is_empty():
			break
	assert_false(mines.get_mines().is_empty(), "eine Mine liegt")
	var mine_at := mines.get_mines()[0].position
	for _frame in 200:
		anchor.position = far
		world.run_frame(FRAME_S)
	var victim := spawn_enemy(world, "skeleton_melee", mine_at)
	victim.hp = 1.0
	var has_corpse := false

	for _frame in 30:
		anchor.position = far
		victim.position = mine_at
		world.run_frame(FRAME_S)
		for mine in mines.get_mines():
			has_corpse = has_corpse or (mine.talent_state != null and mine.talent_state.is_corpse)

	assert_true(has_corpse)


func test_the_mine_layer_lays_one_mine_where_the_blink_starts() -> void:
	_start_with(AbilityHit.SOURCE_RUNE_MINE)
	var world := build_world()
	_choose(world, "mine_layer")
	var far_away := world.get_player().position + Vector2(2000.0, 0.0)
	var enemy := spawn_enemy(world, "skeleton_melee", far_away)
	enemy.hp = 1.0e9
	var mines := world._caster.spell as RuneMineStartSpell
	play_frames(world, 3)
	var before := mines.get_mines().size()
	var start := world._caster._last_player_position

	world._caster.on_blink()
	world.get_player().position += Vector2(300.0, 0.0)
	play_frames(world, 1)

	assert_eq(mines.get_mines().size(), before + 1)
	var at_start := mines.get_mines().filter(
		func(mine: RuneMine) -> bool: return mine.position.distance_to(start) < 1.0
	)
	assert_gt(at_start.size(), 0, "die Mine liegt am Startpunkt des Blinks")
