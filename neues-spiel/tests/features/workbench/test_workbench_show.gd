extends WorkbenchTestCase

# Neu (PRD Item-Umschmieden 7, Etappe 4): das Schauspiel der Werkbank. Beim Neu würfeln lösen sich
# die alten Affix-Zeilen in Glut auf, dann erscheinen die neuen einzeln; ein hohes Tier bekommt
# Funken, Licht und einen eigenen Ton. Ein Klick (oder `skip`) springt ans Ende, mit „Animationen
# reduzieren“ steht sofort das Ergebnis da. Die Zeit läuft über `advance`.


func _lines(tiers: Array[int]) -> Array[GearAffixLine]:
	var affixes: Array[RolledAffix] = []
	for tier in tiers:
		affixes.append(
			SaveFixture.rolled(&"life_regen" if affixes.is_empty() else &"crit_chance", tier, 0.0)
		)
	var piece := SaveFixture.rolled_piece(&"life", 6, 0.0, affixes)
	return GearAffixLines.build(piece, game_content.gear_affixes)


func _play(panel: WorkbenchPanel, new_tiers: Array[int], highlights: Array[bool]) -> WorkbenchShow:
	var show := panel.get_show()
	show.play_reroll(panel.get_affix_block(), _lines([6, 6]), _lines(new_tiers), highlights)
	return show


func test_the_old_rows_dissolve_first_then_the_new_ones_appear() -> void:
	start_workbench()
	var panel := panel_with_hat()
	var config := panel.ui_config

	var show := _play(panel, [5, 4], [false, false, false])

	assert_eq(show.get_phase(), WorkbenchShow.Phase.DISSOLVE)
	assert_eq(panel.get_affix_block().get_row_texts(), _row_texts(_lines([6, 6])))
	show.advance(config.dissolve_s + 0.01)
	assert_eq(show.get_phase(), WorkbenchShow.Phase.REVEAL)
	assert_eq(panel.get_affix_block().get_row_texts(), _row_texts(_lines([5, 4])))


func test_the_show_ends_and_reports_it() -> void:
	start_workbench()
	var panel := panel_with_hat()
	var show := _play(panel, [5, 4], [false, false, false])
	watch_signals(show)

	show.advance(show.get_duration_s() + 0.01)

	assert_false(show.is_running())
	assert_signal_emitted(show, "finished")


func test_a_high_tier_plays_its_sound_once() -> void:
	start_workbench()
	AudioTestHelper.install_probe([SoundEvent.Id.REFORGE_HIGH_TIER])
	var panel := panel_with_hat()

	var show := _play(panel, [2, 1], [false, true, true])
	show.advance(show.get_duration_s() + 0.01)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.REFORGE_HIGH_TIER), 1)
	AudioTestHelper.restore()


func test_skip_jumps_to_the_end_with_the_new_rows() -> void:
	start_workbench()
	var panel := panel_with_hat()
	var show := _play(panel, [5, 4], [false, false, false])

	show.skip()

	assert_eq(show.get_phase(), WorkbenchShow.Phase.DONE)
	assert_eq(panel.get_affix_block().get_row_texts(), _row_texts(_lines([5, 4])))
	for row in panel.get_affix_block().get_rows():
		assert_eq(row.modulate.a, 1.0)


func test_with_reduced_motion_the_show_does_not_run() -> void:
	start_workbench()
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var panel := panel_with_hat()

	var show := _play(panel, [5, 4], [false, true, false])

	assert_false(show.is_running())
	assert_eq(show.get_spark_count(), 0, "keine Funken")


func test_reduced_flashing_dims_the_light() -> void:
	start_workbench()
	var panel := panel_with_hat()
	var full := panel.get_show().get_light_strength()

	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_flashing(true))

	assert_almost_eq(
		panel.get_show().get_light_strength(), full * panel.ui_config.reduced_flash_factor, 0.001
	)


func _row_texts(lines: Array[GearAffixLine]) -> Array[String]:
	var texts: Array[String] = []
	for line in lines:
		texts.append(line.text + (" " + line.tier_text if not line.tier_text.is_empty() else ""))
	return texts
