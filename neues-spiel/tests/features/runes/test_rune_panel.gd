extends UiStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 5.7, Etappe 4): das Runen-Fenster eines Stabs. Es zeigt Stab und
# Eigenschaft, den Platz der Fertigkeits-Rune und die Plätze der Unterstützungs-Runen. Seit PRD
# GUI-Untermenüs P1 öffnet ein Klick auf einen Platz das Fenster „Rune wählen“ (`RunePicker`,
# eigene Tests); die Runenliste mit Filtern steht nicht mehr im Fenster.

const PanelScene = preload("res://src/features/runes/rune_panel.tscn")
const STAFF: String = "staff-1"


func _character(runes: Dictionary[String, int], in_active_grid: bool = true) -> SaveData:
	var staff_entry := GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)
	var active: Array[GridItemEntry] = []
	var storage: Array[GridItemEntry] = []
	if in_active_grid:
		active.append(staff_entry)
	else:
		storage.append(staff_entry)
	var holdings := SaveFixture.holdings_with(
		runes, game_content, ItemHoldings.create(active, storage)
	)
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(&"fireball")}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func _build_panel(follows_active_staff: bool = false) -> RunePanel:
	var panel := PanelScene.instantiate() as RunePanel
	panel.follows_active_staff = follows_active_staff
	add_child_autofree(panel)
	if not follows_active_staff:
		panel.show_staff(STAFF)
	return panel


func test_the_panel_shows_the_staff_its_trait_and_its_slots() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	assert_eq(panel.get_staff_name_text(), "Eisenstab der Salve")
	assert_string_starts_with(panel.get_trait_text(), "Salve: ")
	assert_eq(panel.get_support_slots().size(), 2)
	assert_eq(panel.get_skill_slot().get_rune_item_id(), "skill_rune_fireball")
	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "")
	assert_string_starts_with(panel.get_summary_text(), "Feuerball: 1 Geschoss, Abklingzeit ")


func test_every_slot_is_big_enough_to_hit_and_all_are_the_same_size() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	var skill_size := panel.get_skill_slot().custom_minimum_size
	assert_gte(skill_size.x, 44.0)
	assert_gte(skill_size.y, 44.0)
	for slot in panel.get_support_slots():
		assert_eq(slot.custom_minimum_size, skill_size)


func test_every_slot_has_its_own_caption() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	assert_eq(
		panel.get_slot_captions(),
		["Fertigkeit", "Unterstützung 1", "Unterstützung 2"] as Array[String]
	)


func test_a_click_on_a_slot_opens_the_picker_for_that_slot() -> void:
	start_game_with(_character({"rune_pierce_2": 1}))
	var panel := _build_panel()

	panel.get_support_slots()[1].pressed.emit()

	assert_true(panel.get_picker().is_open())
	assert_eq(panel.get_picker().get_slot_index(), 1)


func test_inside_the_upgrade_panel_name_and_encyclopedia_are_left_to_it() -> void:
	# Im Verbessern-Fenster stehen Name und Enzyklopädie schon (PRD GUI-Untermenüs P1).
	start_game_with(_character({}))
	var panel := PanelScene.instantiate() as RunePanel
	panel.is_embedded = true
	add_child_autofree(panel)
	panel.show_staff(STAFF)

	assert_false((panel.get_node("%StaffNameLabel") as Control).visible)
	assert_false((panel.get_node("%EncyclopediaButton") as Control).visible)


func test_the_panel_of_the_character_screen_follows_the_active_staff() -> void:
	start_game_with(_character({}, false))
	var panel := _build_panel(true)

	assert_true(panel.is_no_staff_hint_visible())

	GameState.move_grid_item(
		GridMove.create(STAFF, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))
	)

	assert_false(panel.is_no_staff_hint_visible())
	assert_eq(panel.get_staff_name_text(), "Eisenstab der Salve")


func test_a_second_conversion_rune_is_greyed_out_and_says_why() -> void:
	# PRD Elemente und Zustände 7: Stecken zwei Wechsel-Runen im Stab, wirkt nur die vordere.
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"lightning_conversion", 1),
		1: SocketedRune.create(&"frost_conversion", 1),
	}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"fireball", supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	var panel := _build_panel()

	var ui := game_content.runes.ui
	assert_false(panel.get_support_slots()[0].tooltip_text.contains(ui.overridden_text))
	assert_string_contains(panel.get_support_slots()[1].tooltip_text, ui.overridden_text)
	assert_false(panel.get_support_slots()[1].tooltip_text.contains("Passt nicht"))


func test_a_slot_in_the_mentor_staff_shows_the_level_the_rune_works_at() -> void:
	# Schwere Glut Stufe 1 wirkt im Kupferstab des Lehrmeisters als Stufe 2: +45 % statt +30 %.
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "copper_staff", 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"heavy_ember", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"fireball", supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	var panel := _build_panel()

	var tooltip := panel.get_support_slots()[0].tooltip_text
	var rune := game_content.runes.get_support_rune(&"heavy_ember")
	assert_string_contains(tooltip, "Stufe 1, wirkt in diesem Stab als Stufe 2")
	assert_string_contains(tooltip, RuneTexts.describe_level(rune, 2, game_content.runes.ui))
	assert_false(tooltip.contains(RuneTexts.describe_level(rune, 1, game_content.runes.ui)))


# PRD Kettenblitz/Pulsschlag 4.4, Etappe 5: Mit dem Kettenblitz im Stab ist eine Projektil-Rune
# ausgegraut und sagt, warum; der Satz des Stabs nennt keine Geschosse.
func test_a_projectile_rune_with_the_chain_lightning_says_it_does_not_work() -> void:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"pierce", 1), 1: SocketedRune.create(&"heavy_ember", 1)
	}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"chain_lightning", supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	var panel := _build_panel()

	assert_string_contains(
		panel.get_support_slots()[0].tooltip_text, "Wirkt nicht mit Kettenblitz (braucht Projektil)"
	)
	assert_false(panel.get_support_slots()[1].tooltip_text.contains("Wirkt nicht"))
	assert_string_starts_with(panel.get_summary_text(), "Kettenblitz: Abklingzeit ")
	assert_false(panel.get_summary_text().contains("Geschoss"))


# Der Stab des Warlocks (Brennglas: bündelt Geschosse) sagt mit dem Kettenblitz unter seiner
# Eigenschaft, dass sie nicht wirkt; auch nach erneutem Zeigen nur einmal.
func test_the_focusing_trait_says_once_that_it_does_not_work_with_the_chain_lightning() -> void:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)]
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"chain_lightning")
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	var panel := _build_panel()

	panel.show_staff(STAFF)

	assert_eq(panel.get_trait_text().count("Wirkt nicht mit Kettenblitz"), 1)


# Wunsch von Daniel (05.12.2026): Auch eine verderbte Rune, die im Stab nicht wirkt (hier eine
# Projektil-Rune mit dem Kettenblitz), erklärt ihren Bonus im Tooltip; vorher nur eine wirkende.
func test_a_corrupted_rune_that_does_not_fit_still_explains_its_bonus() -> void:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"pierce", 4, "corrupted-rune-0")
	}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"chain_lightning", supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	save_data = SaveFixture.with_corrupted_piece(
		save_data, &"pierce", 4, game_content, &"unleashed"
	)
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	var panel := _build_panel()

	var unleashed := game_content.runes.corruption.get_bonus(&"unleashed")
	var tooltip := panel.get_support_slots()[0].tooltip_text
	assert_string_contains(tooltip, "Wirkt nicht mit Kettenblitz (braucht Projektil)")
	assert_string_contains(tooltip, "Entfesselt: " + unleashed.describe())
