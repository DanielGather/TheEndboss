extends ArenaCombatTestCase

# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1, Regel 9): Die Barriere der Figur kommt
# aus den Endwerten (`barrier`) und gilt im Boss-Kampf. Schaden trifft zuerst sie, Aufgeben tötet an
# ihr vorbei. Zahlen von Hand: Leben 100 (Basis), Barriere 30 (Basiswert), Kontaktschaden 10.


func test_the_barrier_of_the_final_stats_starts_full() -> void:
	use_base_stats({Stats.StatKey.BARRIER: 30.0})
	var arena := build_arena()

	assert_eq(arena.get_player_vitals().max_barrier, 30.0)
	assert_eq(arena.get_player_vitals().barrier, 30.0)


func test_a_hit_on_the_figure_takes_the_barrier_first() -> void:
	use_base_stats({Stats.StatKey.BARRIER: 30.0})
	var arena := build_arena()

	arena._damage_player(player_combat_config_of(arena).contact_damage)

	assert_eq(arena.get_player_vitals().barrier, 20.0)
	assert_eq(arena.get_player_vitals().hp, 100.0)


func test_giving_up_kills_the_figure_through_the_barrier() -> void:
	use_base_stats({Stats.StatKey.BARRIER: 300.0})
	var arena := build_arena()
	arena.pause()

	arena.forfeit()

	assert_false(arena.get_player_vitals().is_alive())
	assert_eq(arena.get_player_vitals().barrier, 300.0)


# Die Arena lädt die Barriere mit der BarrierConfig aus boss_arena.tscn: nach 4000 ms Wartezeit
# 25 % je Sekunde, also nach rund 8 s ohne Treffer wieder voll. Ohne Boss (Übungsziel) trifft
# nichts die Figur; höchstens 10 s Frames.
func test_the_barrier_recharges_in_the_arena() -> void:
	use_base_stats({Stats.StatKey.BARRIER: 30.0})
	var arena := build_arena()
	var vitals := arena.get_player_vitals()
	arena._damage_player(30.0)
	assert_eq(vitals.barrier, 0.0)

	var frames := ceili(10.0 / FRAME_S)
	for frame in frames:
		arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 300.0))
		if vitals.barrier >= 30.0:
			break

	assert_eq(vitals.barrier, 30.0)
	assert_eq(vitals.hp, 100.0)
	assert_not_null(player_combat_config_of(arena).barrier)


# Etappe 2 (PRD 4.3): Die Leiste über der Figur zeigt die Barriere mit eigener Zahl, die Hülle liegt
# um die Figur (die Arena hat kein HUD-Leben; die Leiste über der Figur ist die Lebensleiste).
func test_strip_and_shell_show_the_barrier_in_the_arena() -> void:
	use_base_stats({Stats.StatKey.BARRIER: 30.0})
	var arena := build_arena()
	arena._damage_player(10.0)

	arena.run_frame_with_aim(FRAME_S, Vector2(900.0, 300.0))

	var bar := arena.get_node("%PlayerHealthBar") as PlayerHealthBar
	var icon := Stats.get_definition(Stats.StatKey.BARRIER).icon
	assert_eq(bar.get_barrier_strip().get_value_text(), icon + " 20")
	assert_true((arena.get_node("%Player") as PlayerCharacter).get_barrier_shell().visible)


func player_combat_config_of(arena: BossArena) -> PlayerCombatConfig:
	return arena.player_combat_config
