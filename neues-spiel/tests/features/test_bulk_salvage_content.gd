extends UiStateTestCase

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.4, Etappe 4): das Fenster "Einschmelzen". Lager: zwei
# Kupferhüte (hat-1, hat-2), im aktiven Raster ein dritter (hat-a, nie dabei). Erwartet aus der
# echten Config je Kupferhut (3 Kupferbarren, 30 XP, 20 %): 1 Kupferbarren, 1 Kleine Essenz, 6 XP.

const ContentScene = preload("res://src/features/inventory_grid/bulk_salvage_content.tscn")
const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.UI_ITEM_DESTROYED, SoundEvent.Id.GOLD_EARNED])


func after_each() -> void:
	AudioTestHelper.restore()
	super.after_each()


func _start(item_upgrades: Dictionary[String, int] = {}) -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("hat-1", "iron_hat", 0, 0, 0),
		GridItemEntry.create("hat-2", "iron_hat", 2, 0, 0),
	]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "iron_hat", 0, 0, 0)]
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
	assert_string_contains(preview, "2 Stück(e) aus Lager und Taschen bringen:")
	assert_string_contains(preview, "2× Kupferbarren")
	assert_string_contains(preview, "2× Kleine Essenz")
	assert_string_contains(preview, "+12 Schmiede-XP")
	assert_false(_button(content, "SalvageButton").disabled)


func test_upgraded_items_only_count_with_the_checkbox() -> void:
	_start({"hat-1": 1} as Dictionary[String, int])
	var content := _build()
	assert_eq(content.get_candidate_ids(), ["hat-2"] as Array[String])

	(content.get_node("%IncludeUpgradedCheck") as CheckBox).button_pressed = true

	assert_eq(content.get_candidate_ids(), ["hat-1", "hat-2"] as Array[String])
	assert_string_contains(_text(content, "PreviewLabel"), "2 Stück(e)")


func test_salvaging_asks_first_and_then_takes_the_storage_items_only() -> void:
	_start()
	var content := _build()

	_button(content, "SalvageButton").pressed.emit()
	assert_true((content.get_node("%ConfirmBox") as Control).visible)
	assert_string_contains(_text(content, "ConfirmLabel"), "2 Stück(e) wirklich einschmelzen?")
	assert_true(GameState.save_data.holdings.has_instance("hat-1"), "erst nach der Rückfrage")

	_button(content, "ConfirmButton").pressed.emit()

	assert_false(GameState.save_data.holdings.has_instance("hat-1"))
	assert_false(GameState.save_data.holdings.has_instance("hat-2"))
	assert_true(GameState.save_data.holdings.has_instance("hat-a"))
	assert_eq(GameState.save_data.holdings.count_of("essence_small"), 2)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_ITEM_DESTROYED), 1)
	assert_eq(
		_text(content, "ResultLabel"),
		"Eingeschmolzen: 2× Kupferbarren, 2× Kleine Essenz, +12 Schmiede-XP"
	)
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
	assert_string_contains(
		_text(content, "ConfirmLabel"), "Darunter 1 Meisterwerk(e) oder Kunstwerk(e)!"
	)


# Neu (PRD Gold 4, Etappe 3): dieselbe Wahl verkaufen. Kupferhut = 6 Gold.
func test_selling_asks_first_and_then_gives_gold() -> void:
	_start()
	var content := _build()
	assert_eq(_button(content, "SellButton").text, "Verkaufen (12 Gold)")

	_button(content, "SellButton").pressed.emit()
	assert_string_contains(_text(content, "ConfirmLabel"), "2 Stück für 12 Gold verkaufen?")
	assert_eq(_button(content, "ConfirmButton").text, "Ja, verkaufen")
	assert_eq(GameState.get_gold_amount(), 0, "erst nach der Rückfrage")

	_button(content, "ConfirmButton").pressed.emit()

	assert_eq(GameState.get_gold_amount(), 12)
	assert_true(GameState.save_data.holdings.has_instance("hat-a"))
	assert_eq(GameState.save_data.holdings.count_of("essence_small"), 0)
	assert_eq(_text(content, "ResultLabel"), "Verkauft: +12 Gold")
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.GOLD_EARNED), 1)
	assert_true(_button(content, "SellButton").disabled)


func test_the_shop_shows_only_the_sale() -> void:
	_start()
	var content := ContentScene.instantiate() as BulkSalvageContent
	content.shows_salvage = false
	add_child_autofree(content)

	assert_false(_button(content, "SalvageButton").visible)
	assert_eq(_text(content, "PreviewLabel"), "2 Stück(e) aus Lager und Taschen bringen 12 Gold.")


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
