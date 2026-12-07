extends UiStateTestCase

# Item-Umbau Teil 2, Etappe 7 (PRD Item-Umschmieden 8): Der Debug-Item-Geber hat die Zeile
# „Werkbank“ (kostenlos umschmieden, Ausgang des Verderbens erzwingen) und je Ressource der
# Werkbank einen Knopf (sechs Essenzen, Knochenstaub, Geisteressenz, Schwarzglut). Die Zeile setzt
# die Schalter am `GameState`; nach jedem Test stehen sie wieder auf aus.

const DebugItemGiverScene = preload("res://src/features/debug/debug_item_giver.tscn")


func after_each() -> void:
	GameState.debug_free_reforge = false
	GameState.debug_forced_item_corruption = -1
	super.after_each()


func _build_giver() -> DebugItemGiver:
	return add_child_autofree(DebugItemGiverScene.instantiate()) as DebugItemGiver


func _find_row(giver: DebugItemGiver) -> DebugWorkbenchRow:
	for child in giver.get_children():
		if child is DebugWorkbenchRow:
			return child as DebugWorkbenchRow
	return null


func test_the_giver_has_the_workbench_row() -> void:
	start_game_with(SaveFixture.rich_save())
	var row := _find_row(_build_giver())

	assert_not_null(row)
	if row == null:
		return
	var check := row.find_children("*", "CheckBox", true, false)[0] as CheckBox
	assert_eq(check.text, "Werkbank kostenlos")
	var option := row.find_children("*", "OptionButton", true, false)[0] as OptionButton
	var names: Array[String] = []
	for index in option.item_count:
		names.append(option.get_item_text(index))
	assert_eq(
		names,
		["gewürfelt", "Dritter Affix", "Überladen", "Umbruch", "Nichts", "Zerfall"] as Array[String]
	)


func test_the_switches_reach_the_game_state() -> void:
	start_game_with(SaveFixture.rich_save())
	var row := _find_row(_build_giver())

	row.set_free(true)
	row.force_outcome(ItemCorruption.Result.DECAY)

	assert_true(GameState.debug_free_reforge)
	assert_eq(GameState.debug_forced_item_corruption, ItemCorruption.Result.DECAY)
	row.force_outcome(-1)
	assert_eq(GameState.debug_forced_item_corruption, -1)


func test_every_workbench_resource_has_a_give_button() -> void:
	start_game_with(SaveFixture.rich_save())
	var giver := _build_giver()
	var texts: Array[String] = []
	for button in giver.get_node("%ButtonGrid").get_children():
		texts.append((button as Button).text)

	for item_id: String in [
		"essence_small",
		"essence_medium",
		"essence_large",
		"essence_splendid",
		"essence_superior",
		"essence_glorious",
		"bone_dust",
		"spirit_essence",
		"black_ember",
	]:
		var item_name := GameState.game_content.get_display_name(item_id)
		assert_has(texts, "+%d %s" % [giver.config.quantity_per_click, item_name], item_id)
