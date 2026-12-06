extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.4, Etappe 4): das Fenster "Einschmelzen". Lager: zwei
# Helme (hat-1, hat-2), im aktiven Raster ein dritter (hat-a, nie dabei). Erwartet aus der
# echten Config: Der Helm hat seit dem Item-Umbau kein Rezept mehr, gibt also nur 1 Kleine
# Essenz und bringt beim Verkaufen seinen Beute-Wert (20 Gold). Der Rahmen „Riegel“
# (20 Kupferbarren, 20 %) gibt 4 Kupferbarren und 1 Kleine Essenz; Berufs-XP gibt es nicht mehr.

const ContentScene = preload("res://src/features/inventory_grid/bulk_salvage_content.tscn")
const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.UI_ITEM_DESTROYED, SoundEvent.Id.GOLD_EARNED])


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


## `first_item_id`: das Item von hat-1 (ein verbessertes Stück muss Boss-Beute sein, nur sie hat
## Upgrade-Schritte).
func _start(
	item_upgrades: Dictionary[String, int] = {}, first_item_id: String = "gear_head"
) -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("hat-1", first_item_id, 0, 0, 0),
		GridItemEntry.create("hat-2", "gear_head", 2, 0, 0),
	]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "gear_head", 0, 0, 0)]
	start_game_with(
		(
			new_character_with_inventory({})
			. with_storage_grid(storage)
			. with_active_grid(active)
			. with_item_upgrades(item_upgrades)
		)
	)


func _build() -> BulkSalvageContent:
	return add_child_autofree(ContentScene.instantiate()) as BulkSalvageContent


func _text(content: Control, unique_name: String) -> String:
	return (content.get_node("%" + unique_name) as Label).text


func _button(content: Control, unique_name: String) -> Button:
	return content.get_node("%" + unique_name) as Button


func test_the_choice_offers_every_quality_and_starts_at_good() -> void:
	_start()
	var content := _build()

	var option := content.get_node("%TierOption") as OptionButton
	var names: Array[String] = []
	for index in option.item_count:
		names.append(option.get_item_text(index))
	assert_eq(names, ["Normal", "Gut", "Erlesen", "Meisterwerk", "Kunstwerk"] as Array[String])
	assert_eq(option.selected, 1, "Gut")


func test_the_preview_counts_the_storage_and_sums_the_return() -> void:
	_start()
	var content := _build()

	var preview := _text(content, "PreviewLabel")
	assert_string_contains(preview, "2 Stück aus Lager und Taschen bringen:")
	assert_string_contains(preview, "2× Kleine Essenz")
	assert_false(preview.contains("Kupferbarren"), "ohne Rezept keine Barren")
	assert_false(preview.contains("XP"), "keine Berufs-XP")
	assert_false(_button(content, "SalvageButton").disabled)


func test_upgraded_items_only_count_with_the_checkbox() -> void:
	_start({"hat-1": 1} as Dictionary[String, int], "warlock_helm")
	var content := _build()
	assert_eq(content.get_candidate_ids(), ["hat-2"] as Array[String])

	(content.get_node("%IncludeUpgradedCheck") as CheckBox).button_pressed = true

	assert_eq(content.get_candidate_ids(), ["hat-1", "hat-2"] as Array[String])
	assert_string_contains(_text(content, "PreviewLabel"), "2 Stück aus")


func test_salvaging_asks_first_and_then_takes_the_storage_items_only() -> void:
	_start()
	var content := _build()

	_button(content, "SalvageButton").pressed.emit()
	assert_true((content.get_node("%ConfirmBox") as Control).visible)
	assert_string_contains(_text(content, "ConfirmLabel"), "2 Stück wirklich einschmelzen?")
	assert_true(GameState.save_data.holdings.has_instance("hat-1"), "erst nach der Rückfrage")

	_button(content, "ConfirmButton").pressed.emit()

	assert_false(GameState.save_data.holdings.has_instance("hat-1"))
	assert_false(GameState.save_data.holdings.has_instance("hat-2"))
	assert_true(GameState.save_data.holdings.has_instance("hat-a"))
	assert_eq(GameState.save_data.holdings.count_of("essence_small"), 2)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_DESTROYED), 1)
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 0)
	assert_eq(_text(content, "ResultLabel"), "Eingeschmolzen: 2× Kleine Essenz")
	assert_eq(_text(content, "PreviewLabel"), "Nichts zum Einschmelzen.")
	assert_true(_button(content, "SalvageButton").disabled)


# Neu (Daniel 24.11.2026): Alle Qualitäten wählbar; die Rückfrage nennt Meisterwerke und Kunstwerke.
func test_the_question_warns_of_masterworks_and_artworks() -> void:
	_start()
	var qualities: Dictionary[String, int] = {"hat-1": ItemQuality.Tier.MASTERWORK}
	start_game_with(
		GameState.save_data.with_quality_data(
			qualities, {} as Dictionary[String, String], {} as Dictionary[Skills.SkillType, int]
		)
	)
	var content := _build()
	assert_eq(content.get_candidate_ids(), ["hat-2"] as Array[String])
	_button(content, "SalvageButton").pressed.emit()
	assert_false(_text(content, "ConfirmLabel").contains("Meisterwerk"))

	var option := content.get_node("%TierOption") as OptionButton
	option.select(ItemQuality.Tier.ARTWORK)
	option.item_selected.emit(ItemQuality.Tier.ARTWORK)
	_button(content, "SalvageButton").pressed.emit()

	assert_eq(content.get_candidate_ids(), ["hat-1", "hat-2"] as Array[String])
	assert_string_contains(_text(content, "ConfirmLabel"), "Darunter 1 Meisterwerk oder Kunstwerk!")


func test_the_question_counts_several_masterworks_in_the_plural() -> void:
	_start()
	var qualities: Dictionary[String, int] = {
		"hat-1": ItemQuality.Tier.MASTERWORK, "hat-2": ItemQuality.Tier.ARTWORK
	}
	start_game_with(
		GameState.save_data.with_quality_data(
			qualities, {} as Dictionary[String, String], {} as Dictionary[Skills.SkillType, int]
		)
	)
	var content := _build()
	var option := content.get_node("%TierOption") as OptionButton
	option.select(ItemQuality.Tier.ARTWORK)
	option.item_selected.emit(ItemQuality.Tier.ARTWORK)

	_button(content, "SalvageButton").pressed.emit()

	assert_string_contains(
		_text(content, "ConfirmLabel"), "Darunter 2 Meisterwerke oder Kunstwerke!"
	)


## Lager wie in `_start`, dazu ein Ring und ein Rahmen.
func _start_with_kinds() -> void:
	_start()
	var storage: Array[GridItemEntry] = GameState.save_data.storage_grid.duplicate()
	storage.append(GridItemEntry.create("ring", "gear_ring", 4, 0, 0))
	storage.append(GridItemEntry.create("frame", "copper_bar_frame", 0, 4, 0))
	start_game_with(GameState.save_data.with_storage_grid(storage))


func _check(content: Control, unique_name: String) -> CheckBox:
	return content.get_node("%" + unique_name) as CheckBox


# Neu (Daniel 24.11.2026): Ausrüstung, Schmuck und Rahmen einzeln wählbar, Rahmen anfangs aus.
func test_the_kinds_can_be_chosen_and_frames_start_unchecked() -> void:
	_start_with_kinds()
	var content := _build()
	assert_eq(_check(content, "GearCheck").text, "Ausrüstung")
	assert_eq(_check(content, "JewelCheck").text, "Schmuck")
	assert_eq(_check(content, "FrameCheck").text, "Rahmen")
	assert_eq(content.get_candidate_ids(), ["hat-1", "hat-2", "ring"] as Array[String])

	_check(content, "JewelCheck").button_pressed = false
	assert_eq(content.get_candidate_ids(), ["hat-1", "hat-2"] as Array[String])

	_check(content, "FrameCheck").button_pressed = true
	assert_eq(content.get_candidate_ids(), ["hat-1", "hat-2", "frame"] as Array[String])

	_check(content, "GearCheck").button_pressed = false
	_check(content, "FrameCheck").button_pressed = false
	assert_eq(content.get_candidate_ids(), [] as Array[String])
	assert_true(_button(content, "SellButton").disabled)
	assert_true(_button(content, "SalvageButton").disabled)


func test_changing_the_kinds_closes_an_open_question() -> void:
	_start_with_kinds()
	var content := _build()
	_button(content, "SellButton").pressed.emit()

	_check(content, "FrameCheck").button_pressed = true

	assert_false((content.get_node("%ConfirmBox") as Control).visible)
	assert_true(GameState.save_data.holdings.has_instance("frame"))


func test_selling_and_salvaging_gear_keeps_the_frame() -> void:
	for button_name: String in ["SellButton", "SalvageButton"]:
		_start_with_kinds()
		var content := _build()
		_check(content, "JewelCheck").button_pressed = false

		_button(content, button_name).pressed.emit()
		_button(content, "ConfirmButton").pressed.emit()

		var holdings := GameState.save_data.holdings
		assert_false(holdings.has_instance("hat-1"), button_name)
		assert_true(holdings.has_instance("ring"), button_name)
		assert_true(holdings.has_instance("frame"), button_name)


# Ein Rahmen hat ein Rezept (Juwelier): Die Barren kommen anteilig zurück, Berufs-XP nicht mehr.
func test_salvaging_a_frame_gives_ingots_and_essence_but_no_xp() -> void:
	_start_with_kinds()
	var content := _build()
	_check(content, "GearCheck").button_pressed = false
	_check(content, "JewelCheck").button_pressed = false
	_check(content, "FrameCheck").button_pressed = true
	assert_eq(content.get_candidate_ids(), ["frame"] as Array[String])
	var preview := _text(content, "PreviewLabel")
	assert_string_contains(preview, "4× Kupferbarren")
	assert_string_contains(preview, "1× Kleine Essenz")
	assert_false(preview.contains("XP"), preview)

	_button(content, "SalvageButton").pressed.emit()
	_button(content, "ConfirmButton").pressed.emit()

	assert_false(GameState.save_data.holdings.has_instance("frame"))
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 4)
	assert_eq(_text(content, "ResultLabel"), "Eingeschmolzen: 4× Kupferbarren, 1× Kleine Essenz")


# Neu (PRD Gold 4, Etappe 3): dieselbe Wahl verkaufen. Helm = 20 Gold, zwei Helme = 40 Gold.
func test_selling_asks_first_and_then_gives_gold() -> void:
	_start()
	var content := _build()
	assert_eq(_button(content, "SellButton").text, "Verkaufen (40 Gold)")

	_button(content, "SellButton").pressed.emit()
	assert_string_contains(_text(content, "ConfirmLabel"), "2 Stück für 40 Gold verkaufen?")
	assert_eq(_button(content, "ConfirmButton").text, "Ja, verkaufen")
	assert_eq(GameState.get_gold_amount(), 0, "erst nach der Rückfrage")

	_button(content, "ConfirmButton").pressed.emit()

	assert_eq(GameState.get_gold_amount(), 40)
	assert_true(GameState.save_data.holdings.has_instance("hat-a"))
	assert_eq(GameState.save_data.holdings.count_of("essence_small"), 0)
	assert_eq(_text(content, "ResultLabel"), "Verkauft: +40 Gold")
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.GOLD_EARNED), 1)
	assert_true(_button(content, "SellButton").disabled)


func test_the_shop_shows_only_the_sale() -> void:
	_start()
	var content := ContentScene.instantiate() as BulkSalvageContent
	content.shows_salvage = false
	add_child_autofree(content)

	assert_false(_button(content, "SalvageButton").visible)
	assert_eq(_text(content, "PreviewLabel"), "2 Stück aus Lager und Taschen bringen 40 Gold.")
	assert_eq(
		_button(content, "SellButton").theme_type_variation,
		&"PrimaryButton",
		"im Shop ist Verkaufen die Hauptaktion"
	)


func test_cancelling_keeps_everything() -> void:
	_start()
	var content := _build()
	_button(content, "SalvageButton").pressed.emit()

	_button(content, "CancelButton").pressed.emit()

	assert_false((content.get_node("%ConfirmBox") as Control).visible)
	assert_true(GameState.save_data.holdings.has_instance("hat-1"))


func test_the_window_fits_its_content_and_does_not_fill_the_screen() -> void:
	_start()
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%BulkSalvageButton") as Button).pressed.emit()
	await wait_physics_frames(3)

	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	var window := manager.get_open_window(InventoryGrids.BULK_SALVAGE_WINDOW)
	assert_almost_eq(window.size.y, window.get_combined_minimum_size().y, 1.0)
	assert_lt(window.size.y, 600.0)


func test_the_storage_button_opens_the_window_once() -> void:
	_start()
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	var open_button := grids.get_node("%BulkSalvageButton") as Button
	assert_eq(open_button.text, "Einschmelzen / Verkaufen…")

	open_button.pressed.emit()
	open_button.pressed.emit()

	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	assert_eq(manager.get_open_windows().size(), 1)
	var window := manager.get_open_window(InventoryGrids.BULK_SALVAGE_WINDOW)
	assert_eq(window.get_title(), "Einschmelzen und Verkaufen")
	assert_true(window.get_content().get_child(0) is BulkSalvageContent)
