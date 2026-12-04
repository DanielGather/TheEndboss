extends DungeonWorldTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 8): Die zweischneidigen Zusatzboni im echten
# Lauf. Aderlass kostet je Wurf Leben (die HUD-Leiste erfährt es über `player_hp_changed`),
# Glaskern erhöht den Schaden an der Figur. Der Lehrlingsstab trägt den Pulsschlag und eine
# verderbte Schwere Glut. Seit Etappe 9 verpufft ein ausgefallener Wurf (Instabil) sichtbar an der
# Stabspitze; dafür fällt hier jeder Wurf aus (Chance kurz auf 100 %).

const STAFF: String = "staff-bonus"

var _unstable_before: PackedFloat64Array = PackedFloat64Array()


func after_each() -> void:
	super.after_each()
	if _unstable_before.is_empty():
		return
	var unstable := game_content.runes.corruption.get_bonus(&"unstable") as UnstableBonusDef
	unstable.double_chance_percent = _unstable_before[0]
	unstable.fizzle_chance_percent = _unstable_before[1]
	_unstable_before = PackedFloat64Array()


func _start_with_piece(bonus_id: StringName) -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var piece_id := save.meta_progression.corrupted_runes.next_instance_id()
	save = SaveFixture.with_corrupted_piece(save, &"heavy_ember", 1, game_content, bonus_id)
	save = save.with_holdings(save.holdings.without_instance(piece_id))
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"heavy_ember", 1, piece_id)
	}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_PULSE, supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_bloodletting_costs_life_per_cast_and_the_hud_hears_it() -> void:
	_start_with_piece(&"bloodletting")
	without_waves()
	var world := build_world()
	var vitals := world.get_player_vitals()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(90, 0))
	enemy.hp = 1000000.0
	watch_signals(world)
	var full := vitals.hp

	for frame in 120:
		world.run_frame(FRAME_S)
		if vitals.hp < full:
			break

	var bonus := game_content.runes.corruption.get_bonus(&"bloodletting") as BloodlettingBonusDef
	assert_almost_eq(vitals.hp, full - vitals.max_hp * bonus.life_cost_percent / 100.0, 0.5)
	assert_signal_emitted_with_parameters(world, "player_hp_changed", [vitals.hp, vitals.max_hp])


func test_glass_core_raises_the_damage_taken_in_the_run() -> void:
	_start_with_piece(&"glass_core")
	without_waves()
	var world := build_world()

	world.run_frame(FRAME_S)

	var bonus := game_content.runes.corruption.get_bonus(&"glass_core") as GlassCoreBonusDef
	assert_almost_eq(
		world.get_player_vitals().damage_taken_factor,
		1.0 + bonus.damage_taken_percent / 100.0,
		0.0001
	)


func test_a_dropped_cast_fizzles_at_the_staff_tip_in_the_run() -> void:
	var unstable := game_content.runes.corruption.get_bonus(&"unstable") as UnstableBonusDef
	_unstable_before = PackedFloat64Array(
		[unstable.double_chance_percent, unstable.fizzle_chance_percent]
	)
	unstable.double_chance_percent = 0.0
	unstable.fizzle_chance_percent = 100.0
	_start_with_piece(&"unstable")
	without_waves()
	var world := build_world()
	var player := world.get_player()
	var enemy := spawn_enemy(world, "skeleton_melee", player.position + Vector2(90, 0))
	enemy.hp = 1000000.0
	var fizzles: Array[Node] = []

	for frame in 200:
		world.run_frame(FRAME_S)
		fizzles = player.get_parent().find_children("*", "CastFizzle", false, false)
		if not fizzles.is_empty():
			break

	assert_eq(fizzles.size(), 1, "der erste Wurf verpufft")
	assert_eq(enemy.hp, 1000000.0, "nichts getroffen")
