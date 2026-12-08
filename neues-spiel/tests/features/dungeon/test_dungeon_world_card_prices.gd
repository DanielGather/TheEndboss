extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 5.4, Etappe A2): Gläserne Macht kostet im laufenden
# Lauf ein Fünftel des maximalen Lebens; das Leben wird gekappt und die HUD-Leiste erfährt es.


func test_glass_power_lowers_the_maximum_life_during_the_run() -> void:
	without_waves()
	var world := build_world()
	var vitals := world.get_player_vitals()
	var full := vitals.max_hp
	watch_signals(world)

	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade("glass_power")

	assert_almost_eq(vitals.max_hp, full * 0.8, 0.01)
	assert_true(vitals.hp <= vitals.max_hp)
	assert_signal_emitted_with_parameters(world, "player_hp_changed", [vitals.hp, vitals.max_hp])
