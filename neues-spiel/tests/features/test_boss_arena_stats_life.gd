extends ArenaCombatTestCase

# Regel 9 für das Leben der Spielfigur (neu, ohne TS-Vorlage; die Referenz liest sie in
# `readPlayerCombatSnapshot` und `BossGame` aus den Endwerten): Leben aus `max_hp`, Heilung aus
# `hp_regen` (Leben pro Sekunde, Schalter `hp_regen_enabled_in_boss_fight` der `PlayerCombatConfig`)
# und `lifesteal` (Anteil des verursachten Schadens). Je Charakterwert ein Test, der beweist, dass
# er wirkt, dazu echte Ausrüstung und ein Wechsel bei offener Arena. Der Lebensraub rechnet aus dem
# verursachten Schaden vor dem Überlauf, derselben Zahl, die als `CombatRunTotals.damage_dealt` in
# `account_stats.total_damage_dealt` gebucht wird. Feuerball und Abklingzeit:
# test_boss_arena_stats.gd.
#
# Erwartet wird von Hand gerechnet: Basis-Leben 100. Die Stücke tragen je einen gewürfelten
# Grundwert (`single_value`, Wurf 0, `gear_affix_config.tres`): Handschuhe Leben T1 = 36 * 1,5 =
# +54 Leben, Stiefel Lebensregeneration T4 = 0,12 * 1,5 = +0,18 Leben pro Sekunde, Warlock-Ring
# Lebensraub T1 = 0,048 * 1,5 = +7,2 %. Übungsziel (900, 300) mit Radius 60 und Leben 100. Ein
# Treffer braucht rund 54 Frames; Seed 14: kein Krit.

const TARGET_POINT: Vector2 = Vector2(900.0, 300.0)


func _vitals_of(arena: BossArena) -> PlayerVitals:
	return arena.get_player_vitals()


func _hit_the_target_once(arena: BossArena) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, TARGET_POINT)
	Input.action_release(&"fire")
	run_until_resolved(arena, TARGET_POINT)


# max_hp


func test_the_life_starts_full_with_the_max_hp_of_the_final_stats() -> void:
	var arena := build_arena()

	assert_eq(_vitals_of(arena).max_hp, 100.0)
	assert_eq(_vitals_of(arena).hp, 100.0)


func test_the_max_hp_stat_sets_the_life() -> void:
	use_base_stats({Stats.StatKey.MAX_HP: 250.0})
	var arena := build_arena()

	assert_eq(_vitals_of(arena).max_hp, 250.0)
	assert_eq(_vitals_of(arena).hp, 250.0)


func test_equipment_that_adds_life_makes_the_life_bigger() -> void:
	# Handschuhe mit +54 Leben: 100 + 54.
	start_game_with_active_item("gear_hands", single_value(&"life", 1))
	var arena := build_arena()

	assert_eq(_vitals_of(arena).max_hp, 154.0)
	assert_eq(_vitals_of(arena).hp, 154.0)


func test_equipping_while_the_arena_is_open_raises_the_maximum_but_does_not_heal() -> void:
	start_game_with_stored_item("gloves-1", "gear_hands", single_value(&"life", 1))
	var arena := build_arena()
	_vitals_of(arena).take_damage(30.0)

	var equip := GridMove.create(
		"gloves-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(equip).is_ok)

	assert_eq(_vitals_of(arena).max_hp, 154.0)
	assert_eq(_vitals_of(arena).hp, 70.0, "höheres Maximum heilt nicht")


func test_taking_the_equipment_off_while_the_arena_is_open_cuts_the_life_to_the_new_maximum(
) -> void:
	start_game_with_active_item("gear_hands", single_value(&"life", 1))
	var arena := build_arena()
	assert_eq(_vitals_of(arena).hp, 154.0)

	var unequip := GridMove.create(
		"test-gear_hands", GridLayouts.GridName.STORAGE, GridPlacement.create(8, 8, 0)
	)
	assert_true(GameState.move_grid_item(unequip).is_ok)

	assert_eq(_vitals_of(arena).max_hp, 100.0)
	assert_eq(_vitals_of(arena).hp, 100.0)


# hp_regen


func test_the_hp_regen_stat_heals_per_second() -> void:
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))

	assert_almost_eq(_vitals_of(arena).hp, 51.0, 0.0001)


func test_equipment_that_adds_hp_regen_heals() -> void:
	# Stiefel: +0,18 pro Sekunde, eine Sekunde (das Delta ist auf 1000 ms gedeckelt).
	start_game_with_active_item("gear_feet", single_value(&"life_regen", 4))
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))

	assert_almost_eq(_vitals_of(arena).hp, 50.18, 0.0001)


func test_without_hp_regen_nothing_heals() -> void:
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))

	assert_eq(_vitals_of(arena).hp, 50.0)


func test_regeneration_never_heals_above_the_maximum() -> void:
	use_base_stats({Stats.StatKey.HP_REGEN: 1000.0})
	var arena := build_arena()
	_vitals_of(arena).take_damage(10.0)

	arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))

	assert_eq(_vitals_of(arena).hp, 100.0)


func test_regeneration_can_be_switched_off_by_the_player_combat_config() -> void:
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var arena := build_arena()
	var without_regen := arena.player_combat_config.duplicate() as PlayerCombatConfig
	without_regen.hp_regen_enabled_in_boss_fight = false
	arena.player_combat_config = without_regen
	_vitals_of(arena).take_damage(50.0)

	arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))

	assert_eq(_vitals_of(arena).hp, 50.0)


func test_a_longer_frame_is_capped_before_it_heals() -> void:
	# 5 s Stillstand des Fensters: Es zählt nur das gedeckelte Delta (1000 ms), also +10.
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	arena.run_frame_with_aim(5.0, Vector2(100.0, 902.0))

	assert_almost_eq(_vitals_of(arena).hp, 60.0, 0.0001)


# lifesteal


func test_the_lifesteal_stat_heals_a_share_of_the_damage_dealt() -> void:
	# Schaden 10 (kein Krit), 50 % Lebensraub: +5.
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	_hit_the_target_once(arena)

	assert_almost_eq(_vitals_of(arena).hp, 55.0, 0.0001)


func test_lifesteal_shows_a_heal_number_above_the_player() -> void:
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)
	var numbers_before := arena.find_child("DamageNumbers", true, false).get_child_count()

	_hit_the_target_once(arena)

	# Eine Zahl für den Treffer, eine für die Heilung.
	assert_eq(arena.find_child("DamageNumbers", true, false).get_child_count(), numbers_before + 2)


func test_without_a_heal_there_is_no_heal_number() -> void:
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := build_arena()
	var numbers_before := arena.find_child("DamageNumbers", true, false).get_child_count()

	# Volles Leben: nichts zu heilen, nur die Zahl des Treffers.
	_hit_the_target_once(arena)

	assert_eq(arena.find_child("DamageNumbers", true, false).get_child_count(), numbers_before + 1)


func test_equipment_that_adds_lifesteal_heals_on_a_hit() -> void:
	# Warlock-Ring: +7,2 % Lebensraub, sonst nichts. Schaden 1 (kein Krit mit Seed 14: 0,9965 gegen
	# 5 %): +0,072.
	start_game_with_active_item("warlock_ring", single_value(&"lifesteal", 1))
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	_hit_the_target_once(arena)

	assert_almost_eq(_vitals_of(arena).hp, 50.072, 0.0001)


func test_the_lifesteal_counts_the_full_damage_before_the_overflow() -> void:
	# Schaden 250 gegen ein Ziel mit Leben 100: Der Überlauf zählt mit. 10 % davon sind 25, nicht
	# 10 (nur das Leben des Ziels). Dieselbe Zahl (250) wird später als
	# `CombatRunTotals.damage_dealt` in `account_stats.total_damage_dealt` gebucht.
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 250.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.1
		}
	)
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	_hit_the_target_once(arena)

	assert_almost_eq(_vitals_of(arena).hp, 75.0, 0.0001)
	assert_eq(arena.get_damage_dealt(), 250.0)
	assert_eq(CombatRunTotals.create(arena.get_damage_dealt(), 0).damage_dealt, 250.0)
	assert_eq(target_of(arena).state.total_damage, 250.0, "dieselbe Zahl am Ziel")


func test_the_lifesteal_never_heals_above_the_maximum() -> void:
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 100.0,
			Stats.StatKey.CRIT_CHANCE: 0.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := build_arena()
	_vitals_of(arena).take_damage(10.0)

	_hit_the_target_once(arena)

	assert_eq(_vitals_of(arena).hp, 100.0)


func test_without_lifesteal_a_hit_does_not_heal() -> void:
	use_base_stats({Stats.StatKey.ATTACK_DAMAGE: 10.0, Stats.StatKey.CRIT_CHANCE: 0.0})
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	_hit_the_target_once(arena)

	assert_eq(_vitals_of(arena).hp, 50.0)


func test_a_crit_heals_by_the_crit_damage() -> void:
	# 100 % Krit, Schaden 10, Krit-Schaden 2: 20 verursacht, 50 % Lebensraub: +10.
	use_base_stats(
		{
			Stats.StatKey.ATTACK_DAMAGE: 10.0,
			Stats.StatKey.CRIT_CHANCE: 1.0,
			Stats.StatKey.LIFESTEAL: 0.5
		}
	)
	var arena := build_arena()
	_vitals_of(arena).take_damage(50.0)

	_hit_the_target_once(arena)

	assert_almost_eq(_vitals_of(arena).hp, 60.0, 0.0001)
	assert_eq(arena.get_damage_dealt(), 20.0)
