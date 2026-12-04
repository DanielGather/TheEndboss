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


func player_combat_config_of(arena: BossArena) -> PlayerCombatConfig:
	return arena.player_combat_config
