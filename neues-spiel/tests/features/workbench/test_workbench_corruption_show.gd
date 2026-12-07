extends WorkbenchTestCase

# Item-Umbau Teil 2, Etappe 6 (PRD Item-Umschmieden 7, Schauspiel): das Verderben in der Werkbank.
# Erst laufen glimmende Risse über die Werte (Einfluss), dann zeigt sich der Ausgang mit eigenem
# Bild und Ton: der neue Affix erscheint in Karmesin, Überladen glüht weiß auf, Umbruch formt eine
# Zeile neu, bei Nichts erlöschen die Risse, bei Zerfall zerfällt die Zeile zu Asche (erst am Ende
# fehlt sie). Mit „Animationen reduzieren“ steht sofort das Ergebnis da, ohne Funken und Risse.

const OUTCOME_SOUNDS: Dictionary[ItemCorruption.Result, SoundEvent.Id] = {
	ItemCorruption.Result.THIRD_AFFIX: SoundEvent.Id.ITEM_CORRUPTION_THIRD_AFFIX,
	ItemCorruption.Result.OVERLOAD: SoundEvent.Id.ITEM_CORRUPTION_OVERLOAD,
	ItemCorruption.Result.UPHEAVAL: SoundEvent.Id.ITEM_CORRUPTION_UPHEAVAL,
	ItemCorruption.Result.NOTHING: SoundEvent.Id.ITEM_CORRUPTION_NOTHING,
	ItemCorruption.Result.DECAY: SoundEvent.Id.ITEM_CORRUPTION_DECAY,
}


func _lines(affix_ids: Array[StringName]) -> Array[GearAffixLine]:
	var affixes: Array[RolledAffix] = []
	for affix_id in affix_ids:
		affixes.append(SaveFixture.rolled(affix_id, 5, 0.0))
	var piece := SaveFixture.rolled_piece(&"life", 6, 0.0, affixes)
	return GearAffixLines.build(piece, game_content.gear_affixes)


func _texts(lines: Array[GearAffixLine]) -> Array[String]:
	var texts: Array[String] = []
	for line in lines:
		texts.append(line.text + (" " + line.tier_text if not line.tier_text.is_empty() else ""))
	return texts


func _play(
	panel: WorkbenchPanel,
	result: ItemCorruption.Result,
	new_ids: Array[StringName],
	changed_index: int
) -> WorkbenchShow:
	var show := panel.get_show()
	show.play_corruption(
		panel.get_affix_block(), _lines([&"life_regen"]), _lines(new_ids), result, changed_index
	)
	return show


func test_the_cracks_run_in_first_then_the_outcome_shows() -> void:
	start_workbench()
	var panel := panel_with_hat(&"corrupt")
	var config := panel.ui_config

	var show := _play(panel, ItemCorruption.Result.THIRD_AFFIX, [&"life_regen", &"crit_chance"], 1)

	assert_eq(show.get_phase(), WorkbenchShow.Phase.CORRUPT_INFLOW)
	assert_true(show.has_cracks(), "Risse über den Werten")
	assert_eq(panel.get_affix_block().get_row_texts(), _texts(_lines([&"life_regen"])))
	show.advance(config.corruption_inflow_s + 0.01)
	assert_eq(show.get_phase(), WorkbenchShow.Phase.CORRUPT_FINALE)
	assert_eq(
		panel.get_affix_block().get_row_texts(), _texts(_lines([&"life_regen", &"crit_chance"]))
	)
	show.advance(show.get_duration_s())
	assert_false(show.is_running())
	assert_false(show.has_cracks(), "die Risse sind weg")


func test_the_cracks_scatter_crimson_sparks() -> void:
	start_workbench()
	var panel := panel_with_hat(&"corrupt")

	var show := _play(panel, ItemCorruption.Result.NOTHING, [&"life_regen"], -1)
	await wait_process_frames(2)

	assert_gt(show.get_spark_count(), 0)


func test_decay_crumbles_the_row_before_it_is_gone() -> void:
	start_workbench()
	var panel := panel_with_hat(&"corrupt")
	var config := panel.ui_config
	var show := _play(panel, ItemCorruption.Result.DECAY, [], 0)

	show.advance(config.corruption_inflow_s + 0.01)

	assert_eq(show.get_phase(), WorkbenchShow.Phase.CORRUPT_FINALE)
	assert_eq(
		panel.get_affix_block().get_row_texts(),
		_texts(_lines([&"life_regen"])),
		"die Zeile zerfällt noch"
	)
	show.skip()
	assert_eq(panel.get_affix_block().get_row_texts(), _texts(_lines([])))


func test_each_outcome_plays_its_own_sound_once() -> void:
	start_workbench()
	var panel := panel_with_hat(&"corrupt")
	for result: ItemCorruption.Result in OUTCOME_SOUNDS:
		AudioTestHelper.install_probe(
			[SoundEvent.Id.ITEM_CORRUPTION_START, OUTCOME_SOUNDS[result]] as Array[SoundEvent.Id]
		)

		var show := _play(panel, result, [&"life_regen"], 0)
		show.advance(panel.ui_config.corruption_inflow_s + 0.01)
		show.advance(show.get_duration_s())

		assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.ITEM_CORRUPTION_START), 1, str(result))
		assert_eq(AudioTestHelper.count_voices(OUTCOME_SOUNDS[result]), 1, str(result))
		AudioTestHelper.restore()


func test_skip_ends_with_the_new_rows_and_without_cracks() -> void:
	start_workbench()
	var panel := panel_with_hat(&"corrupt")
	var show := _play(panel, ItemCorruption.Result.OVERLOAD, [&"life_regen"], -1)

	show.skip()

	assert_eq(show.get_phase(), WorkbenchShow.Phase.DONE)
	assert_false(show.has_cracks())
	assert_eq(panel.get_affix_block().get_row_texts(), _texts(_lines([&"life_regen"])))
	for row in panel.get_affix_block().get_rows():
		assert_null(row.material, "kein Shader bleibt an der Zeile")


func test_with_reduced_motion_the_result_stands_at_once() -> void:
	start_workbench()
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var panel := panel_with_hat(&"corrupt")

	var show := _play(panel, ItemCorruption.Result.UPHEAVAL, [&"crit_chance"], 0)

	assert_false(show.is_running())
	assert_false(show.has_cracks())
	assert_eq(show.get_spark_count(), 0, "keine Funken")
	assert_eq(panel.get_affix_block().get_row_texts(), _texts(_lines([&"crit_chance"])))
