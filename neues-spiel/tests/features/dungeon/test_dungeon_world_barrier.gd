extends DungeonWorldTestCase

# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1, Regel 9): Die Barriere der Figur kommt
# im Dungeon aus den gewichteten Endwerten (`barrier`, Gewicht 1) und schluckt Schaden vor dem
# Leben. Zahlen von Hand: Leben 100 (Basis), Barriere 30 (Basiswert), ein Treffer von 20.


func before_each() -> void:
	super.before_each()
	without_waves()
	var content := game_content.duplicate() as GameContent
	var character := game_content.character_config.duplicate() as CharacterConfig
	var barrier := StatRange.new()
	barrier.default_value = 30.0
	character.barrier = barrier
	content.character_config = character
	GameState.setup(content, SaveService)
	start_game_with(SaveData.create_new(content))


func test_the_barrier_of_the_final_stats_starts_full() -> void:
	var world := build_world()

	assert_eq(world.get_player_vitals().max_barrier, 30.0)
	assert_eq(world.get_player_vitals().barrier, 30.0)


func test_a_hit_takes_the_barrier_first_then_the_life() -> void:
	var world := build_world()
	var vitals := world.get_player_vitals()

	world._damage_player(20.0)

	assert_eq(vitals.barrier, 10.0)
	assert_eq(vitals.hp, vitals.max_hp)

	world._damage_player(20.0)

	assert_eq(vitals.barrier, 0.0)
	assert_eq(vitals.hp, vitals.max_hp - 10.0)


func test_the_barrier_recharges_in_the_run() -> void:
	var world := build_world()
	var vitals := world.get_player_vitals()
	world._damage_player(30.0)

	vitals.tick(world.player_combat_config.barrier.recharge_delay_ms + 4000.0)

	assert_eq(vitals.barrier, 30.0)


# Etappe 2 (PRD 4.3): Leiste über der Figur, Hülle und HUD zeigen die Barriere des Laufs.
func test_strip_shell_and_hud_show_the_barrier() -> void:
	var world := build_world()
	world._damage_player(5.0)

	world._update_player_view()

	var bar := world.get_node("%PlayerHealthBar") as PlayerHealthBar
	var icon := Stats.get_definition(Stats.StatKey.BARRIER).icon
	assert_eq(bar.get_barrier_strip().get_value_text(), icon + " 25")
	assert_true((world.get_node("%Player") as PlayerCharacter).get_barrier_shell().visible)
	var hud_bar := world.get_node("%Hud").get_node("%BarrierBar") as LabeledProgressBar
	assert_true(hud_bar.visible)
