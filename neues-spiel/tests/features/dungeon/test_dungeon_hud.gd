extends GutTest

# Neu (die Referenz hat keine Tests zu DungeonHud.tsx): Leben ("HP: 87 / 100", aufgerundet wie
# `Math.ceil`), EXP-Leiste mit Level, Zeit (m:ss), Welle, Kills, lebende Gegner und der Hinweis auf
# die Pause aus der InputMap. Config aus `DungeonConfigFixture`: EXP-Schwellen 10, 15, 22; Wellen à
# 30 s.

const HudScene = preload("res://src/features/dungeon/ui/dungeon_hud.tscn")


func _build_hud() -> DungeonHud:
	var hud := HudScene.instantiate() as DungeonHud
	add_child_autofree(hud)
	return hud


func _caption(hud: DungeonHud, bar_name: String) -> String:
	return (hud.get_node("%" + bar_name).get_node("%CaptionLabel") as Label).text


func _fill(hud: DungeonHud, bar_name: String) -> float:
	var bar := hud.get_node("%" + bar_name).get_node("%Bar") as ProgressBar
	return bar.value / bar.max_value


func _running_run() -> DungeonRun:
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	run.start()
	return run


func test_the_hud_does_not_catch_clicks() -> void:
	assert_eq(_build_hud().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_the_hp_is_rounded_up_and_the_maximum_rounded() -> void:
	var hud := _build_hud()

	hud.show_hp(86.2, 100.4)

	assert_eq(_caption(hud, "HpBar"), "HP: 87 / 100")
	assert_almost_eq(_fill(hud, "HpBar"), 86.2 / 100.4, 0.001)


func test_a_little_life_left_still_shows_one() -> void:
	var hud := _build_hud()

	hud.show_hp(0.4, 100.0)

	assert_eq(_caption(hud, "HpBar"), "HP: 1 / 100")


func test_without_a_maximum_the_bar_is_empty() -> void:
	var hud := _build_hud()

	hud.show_hp(0.0, 0.0)

	assert_eq(_fill(hud, "HpBar"), 0.0)


func test_the_run_shows_level_xp_time_kills_and_enemies() -> void:
	var hud := _build_hud()
	var run := _running_run()
	run.advance_time(65400.0)
	run.get_leveling().gain_xp(13)
	run.record_kills(7)

	hud.show_run(run, 12)

	assert_eq(_caption(hud, "XpBar"), "Level 2 · 3 / 15 EXP")
	assert_almost_eq(_fill(hud, "XpBar"), 3.0 / 15.0, 0.001)
	assert_eq((hud.get_node("%TimeLabel") as Label).text, "Zeit 1:05")
	assert_eq((hud.get_node("%KillsLabel") as Label).text, "Kills 7")
	assert_eq((hud.get_node("%EnemiesLabel") as Label).text, "Gegner 12")


func test_a_new_run_starts_with_zero_time() -> void:
	var hud := _build_hud()

	hud.show_run(_running_run(), 0)

	assert_eq((hud.get_node("%TimeLabel") as Label).text, "Zeit 0:00")
	assert_eq(_caption(hud, "XpBar"), "Level 1 · 0 / 10 EXP")


# PRD Barriere 4.3 (Etappe 2): Die Barriere steht als eigener Balken über dem Leben, mit Symbol und
# eigener Zahl (aufgerundet wie das Leben); ohne Barriere bleibt er weg (kein Platz im HUD).
func test_the_barrier_bar_sits_above_the_life_with_symbol_and_number() -> void:
	var hud := _build_hud()

	hud.show_barrier(15.2, 20.0)

	var icon := Stats.get_definition(Stats.StatKey.BARRIER).icon
	assert_true(hud.get_node("%BarrierBar").visible)
	assert_eq(_caption(hud, "BarrierBar"), icon + " Barriere: 16 / 20")
	assert_almost_eq(_fill(hud, "BarrierBar"), 15.2 / 20.0, 0.001)
	assert_lt(
		hud.get_node("%BarrierBar").get_index(),
		hud.get_node("%HpBar").get_index(),
		"über dem Leben"
	)


func test_without_barrier_the_barrier_bar_is_hidden() -> void:
	var hud := _build_hud()

	assert_false(hud.get_node("%BarrierBar").visible, "beim Start")
	hud.show_barrier(20.0, 20.0)
	hud.show_barrier(0.0, 0.0)

	assert_false(hud.get_node("%BarrierBar").visible)


func test_the_barrier_bar_has_the_accent_color_and_a_slanted_edge() -> void:
	var hud := _build_hud()
	var accent := (
		(load("res://src/config/combat/barrier_config.tres") as BarrierConfig).accent_color
	)

	hud.show_barrier(20.0, 20.0)

	var bar := hud.get_node("%BarrierBar").get_node("%Bar") as ProgressBar
	var fill := bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	assert_eq(Color(fill.bg_color, 1.0), accent)
	assert_ne(fill.skew.x, 0.0, "Rauten-Kante")
	assert_true(bar.material is ShaderMaterial, "Schimmer")


func test_the_shimmer_runs_over_the_laid_out_width_of_the_barrier_bar() -> void:
	var hud := _build_hud()
	hud.show_barrier(20.0, 20.0)
	await wait_process_frames(3)

	var barrier_bar := hud.get_node("%BarrierBar") as LabeledProgressBar
	var shimmer := (barrier_bar.get_node("%Bar") as ProgressBar).material as ShaderMaterial
	assert_gt(barrier_bar.size.x, 100.0)
	assert_almost_eq(shimmer.get_shader_parameter(&"bar_width") as float, barrier_bar.size.x, 0.5)
