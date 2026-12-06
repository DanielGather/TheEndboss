extends ArenaCombatTestCase

# Regel 9 für den Feuerball (neu, ohne TS-Vorlage; die Referenz hatte beim Feuerball den Fehler,
# dass 100 % Krit-Chance keinen Effekt hatte, weil der Schaden fest in der Config stand): Jede Zahl
# des Feuerballs kommt aus den Endwerten (`GameState.get_final_stats()`): Schaden aus
# `attack_damage`, Krit aus `crit_chance` und `crit_damage`, Abklingzeit aus `cooldown_reduction`.
# Die `FireballConfig` hat keinen zweiten Wert dafür. Je Charakterwert ein Test, der beweist, dass
# er wirkt, dazu die echte Ausrüstung im aktiven Raster und ein Wechsel der Ausrüstung bei offener
# Arena (`stats_changed`). Blink und Leben: test_boss_arena_stats_blink.gd und
# test_boss_arena_stats_life.gd; das Tempo: test_boss_arena_movement.gd.
#
# Erwartet wird von Hand gerechnet: Basis-Charakterwerte aus `character_config.tres` (Schaden 1,
# Krit-Chance 5 %, Krit-Schaden 2, Abklingzeit-Verringerung 0). Die Stücke tragen je einen
# gewürfelten Grundwert (`single_value`, Wurf 0, `gear_affix_config.tres`): Beinschienen
# Angriffsschaden T2 = 0,10 * 1,5 = +0,15; Warlock-Ring Krit-Chance T3 = 0,032 * 1,5 = +4,8 % oder
# Abklingzeitverringerung T2 = 0,04 * 1,5 = +6 %. Basis-Abklingzeit des Feuerballs 0,5 s. Der erste
# Schuss fällt im ersten Frame; danach tickt jeder Frame 16 ms. Seed 14: erster Wurf 0,9965.

const AIM_LEFT: Vector2 = Vector2(100.0, 902.0)


func _fire_once(arena: BossArena) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, AIM_LEFT)


## Wie viele Frames nach dem ersten Schuss vergehen, bis der nächste fällt (gehaltenes `fire`).
func _frames_until_the_second_shot(arena: BossArena) -> int:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, AIM_LEFT)
	var frames := 1
	while weapon_of(arena).get_projectiles().size() < 2 and frames < 200:
		arena.run_frame_with_aim(FRAME_S, AIM_LEFT)
		frames += 1
	return frames


# attack_damage


func test_the_damage_of_a_shot_is_the_attack_damage_stat() -> void:
	use_base_stats({Stats.StatKey.ATTACK_DAMAGE: 7.5, Stats.StatKey.CRIT_CHANCE: 0.0})
	var arena := build_arena()

	_fire_once(arena)

	assert_eq(last_launch_damage(arena).damage, 7.5)
	assert_false(last_launch_damage(arena).is_crit)


func test_equipment_that_adds_attack_damage_makes_the_shot_stronger() -> void:
	# Ohne Ausrüstung 1, mit den Beinschienen (+0,15 Angriffsschaden) 1,15.
	var bare_arena := build_arena()
	_fire_once(bare_arena)
	assert_eq(last_launch_damage(bare_arena).damage, 1.0)
	Input.action_release(&"fire")

	start_game_with_active_item("gear_legs", single_value(&"attack_damage", 2))
	var equipped_arena := build_arena()
	_fire_once(equipped_arena)

	assert_almost_eq(last_launch_damage(equipped_arena).damage, 1.15, 0.0001)


# crit_chance und crit_damage


func test_a_crit_chance_of_100_percent_makes_every_hit_a_crit() -> void:
	# Die Regression der Referenz: Bei 100 % Krit-Chance muss JEDER Treffer ein Krit sein.
	use_base_stats({Stats.StatKey.CRIT_CHANCE: 1.0})
	var arena := build_arena()
	Input.action_press(&"fire")

	run_frames(arena, 160, Vector2(900.0, 300.0))

	var state := target_of(arena).state
	assert_gt(state.hit_count, 2, "mehrere Treffer in 160 Frames")
	assert_eq(state.crit_count, state.hit_count, "jeder Treffer ein Krit")


func test_a_crit_chance_of_0_percent_never_crits() -> void:
	use_base_stats({Stats.StatKey.CRIT_CHANCE: 0.0})
	var arena := build_arena()
	weapon_of(arena).rng = seeded(28)
	Input.action_press(&"fire")

	run_frames(arena, 160, Vector2(900.0, 300.0))

	var state := target_of(arena).state
	assert_gt(state.hit_count, 2)
	assert_eq(state.crit_count, 0, "auch mit dem kleinen Wurf von Seed 28 kein Krit")


func test_the_crit_damage_stat_is_the_factor_of_a_crit() -> void:
	# Schaden 2, Krit-Schaden 3,5, 100 % Krit: 7.
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 2.0,
			Stats.StatKey.CRIT_CHANCE: 1.0,
			Stats.StatKey.CRIT_DAMAGE: 3.5
		}
	)
	var arena := build_arena()

	_fire_once(arena)

	assert_eq(last_launch_damage(arena).damage, 7.0)
	assert_true(last_launch_damage(arena).is_crit)


func test_equipment_that_adds_crit_chance_turns_a_borderline_roll_into_a_crit() -> void:
	# Seed 39: erster Wurf 0,0909. Mit der Basis-Krit-Chance von 5 % ist das kein Krit, mit dem
	# Warlock-Ring (+4,8 % = 9,8 %) schon.
	var bare_arena := build_arena()
	weapon_of(bare_arena).rng = seeded(39)
	_fire_once(bare_arena)
	assert_false(last_launch_damage(bare_arena).is_crit, "5 %: 0,0909 reicht nicht")
	Input.action_release(&"fire")

	start_game_with_active_item("warlock_ring", single_value(&"crit_chance", 3))
	var ring_arena := build_arena()
	weapon_of(ring_arena).rng = seeded(39)
	_fire_once(ring_arena)

	assert_almost_eq(GameState.get_final_stats().crit_chance.total, 0.098, 0.0001)
	assert_true(last_launch_damage(ring_arena).is_crit, "9,8 %: 0,0909 ist ein Krit")


# cooldown_reduction


func test_a_cooldown_reduction_of_40_percent_shortens_the_fireball_cooldown() -> void:
	# 0,5 s mit 40 % = 300 ms: Der zweite Schuss fällt im 20. Frame (19 Ticks zu 16 ms = 304 ms),
	# nicht im 33. wie ohne Verringerung.
	use_base_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.4})
	var arena := build_arena()

	assert_eq(_frames_until_the_second_shot(arena), 20)


func test_without_a_cooldown_reduction_the_second_shot_falls_in_frame_33() -> void:
	var arena := build_arena()

	assert_eq(_frames_until_the_second_shot(arena), 33)


func test_equipment_that_adds_cooldown_reduction_shortens_the_cooldown() -> void:
	# Warlock-Ring: +6 %: 470 ms. 29 Ticks zu 16 ms sind 464 ms (zu früh), 30 Ticks 480 ms: Der
	# zweite Schuss fällt im 31. Frame.
	start_game_with_active_item("warlock_ring", single_value(&"cooldown_reduction", 2))
	var arena := build_arena()

	assert_eq(_frames_until_the_second_shot(arena), 31)


func test_the_cooldown_is_shown_shortened_by_the_reduction() -> void:
	use_base_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.4})
	var arena := build_arena()

	_fire_once(arena)

	assert_eq(weapon_of(arena).get_cooldown().get_remaining_ms(), 300.0)


# Ausrüstung wechseln bei offener Arena (`stats_changed`)


func test_equipping_while_the_arena_is_open_changes_the_next_shot() -> void:
	start_game_with_stored_item("legs-1", "gear_legs", single_value(&"attack_damage", 2))
	var arena := build_arena()
	_fire_once(arena)
	assert_eq(last_launch_damage(arena).damage, 1.0, "noch im Lager: kein Bonus")
	Input.action_release(&"fire")
	run_frames(arena, 40, AIM_LEFT)

	var equip := GridMove.create(
		"legs-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(equip).is_ok)
	_fire_once(arena)

	assert_almost_eq(last_launch_damage(arena).damage, 1.15, 0.0001)


func test_taking_the_equipment_off_while_the_arena_is_open_lowers_the_next_shot() -> void:
	start_game_with_active_item("gear_legs", single_value(&"attack_damage", 2))
	var arena := build_arena()
	_fire_once(arena)
	assert_almost_eq(last_launch_damage(arena).damage, 1.15, 0.0001)
	Input.action_release(&"fire")
	run_frames(arena, 40, AIM_LEFT)

	var unequip := GridMove.create(
		"test-gear_legs", GridLayouts.GridName.STORAGE, GridPlacement.create(8, 8, 0)
	)
	assert_true(GameState.move_grid_item(unequip).is_ok)
	_fire_once(arena)

	assert_eq(last_launch_damage(arena).damage, 1.0)


# Die Config des Feuerballs kennt keinen zweiten Wert


func test_the_arena_does_not_read_damage_or_crit_from_the_fireball_config() -> void:
	# Eine FireballConfig ohne Schaden-Felder (Regel 9, test_fireball_config.gd): Der Schaden kann
	# gar nicht von dort kommen; hier der Gegenbeweis an der Arena: Ändert man die Config, ändert
	# sich der Schaden nicht.
	use_base_stats({Stats.StatKey.ATTACK_DAMAGE: 4.0, Stats.StatKey.CRIT_CHANCE: 0.0})
	var arena := build_arena()
	var other := weapon_of(arena).fireball_config.duplicate() as FireballConfig
	other.projectile_speed = 100.0
	other.base_cooldown_s = 9.0
	weapon_of(arena).fireball_config = other

	_fire_once(arena)

	assert_eq(last_launch_damage(arena).damage, 4.0)
