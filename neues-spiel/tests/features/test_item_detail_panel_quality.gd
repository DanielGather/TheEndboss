extends ItemDetailPanelTestCase

# Neu, ohne TS-Vorlage (Wunsch von Daniel, Etappe 4): Wählt man ein Item per Rechtsklick, zeigt das
# Detail-Fenster auch seine Qualität, nicht nur der Infokasten beim Drüberfahren: Name mit Stufe
# in der Farbe der Stufe, die Zeile "Qualität: ..." und bei einem Kunstwerk den Effekt mit
# Erklärung. Die Werte dort schließen die Qualität ein (siehe test_character_stats_quality.gd).
# Der Ring ist ein Warlock-Ring mit `ring_values`: Krit-Chance 0,024 * 1,5 = 0,036.

const TIER := ItemQuality.Tier
const QUALITY_RING: String = "quality-ring"


func _start_with_ring(tier: ItemQuality.Tier, effect_id: String = "") -> void:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = [GridItemEntry.create(QUALITY_RING, "warlock_ring", 0, 0, 0)]
	var qualities: Dictionary[String, int] = {}
	if tier != TIER.NORMAL:
		qualities[QUALITY_RING] = tier
	var effects: Dictionary[String, String] = {}
	if not effect_id.is_empty():
		effects[QUALITY_RING] = effect_id
	start_game_with(
		SaveFixture.with_affixes(
			base.with_active_grid(active).with_quality_data(qualities, effects),
			QUALITY_RING,
			ring_values()
		)
	)


func _quality_lines(panel: ItemDetailPanel) -> Array[String]:
	var lines: Array[String] = []
	for label in panel.find_children("QualityLine*", "Label", true, false):
		lines.append((label as Label).text)
	return lines


func test_the_name_shows_the_quality_in_its_color() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var panel := build_panel()

	panel.show_selection(QUALITY_RING)

	assert_eq(label_text(panel, "NameLabel"), "Warlock-Ring (Meisterwerk)")
	var name_label := panel.get_node("%NameLabel") as Label
	assert_eq(name_label.get_theme_color(&"font_color"), Color("9b6bff"))


func test_the_quality_line_is_shown() -> void:
	_start_with_ring(TIER.FINE)
	var panel := build_panel()

	panel.show_selection(QUALITY_RING)

	assert_eq(_quality_lines(panel), ["Qualität: Erlesen (+10 %)"] as Array[String])


func test_an_artwork_shows_its_effect_and_explanation() -> void:
	_start_with_ring(TIER.ARTWORK, "spark_shield")
	var panel := build_panel()

	panel.show_selection(QUALITY_RING)

	var effect := game_content.artwork_effect_pool.get_effect("spark_shield")
	assert_eq(
		_quality_lines(panel),
		(
			[
				"Qualität: Kunstwerk (+30 %)",
				"Kunstwerk-Effekt: Funkenschild",
				effect.describe(),
			]
			as Array[String]
		)
	)


func test_a_normal_item_has_the_plain_name_and_no_quality_line() -> void:
	_start_with_ring(TIER.NORMAL)
	var panel := build_panel()

	panel.show_selection(QUALITY_RING)

	assert_eq(label_text(panel, "NameLabel"), "Warlock-Ring")
	assert_eq(_quality_lines(panel), [] as Array[String])


func test_selecting_another_item_removes_the_quality_lines_and_color() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var panel := build_panel()
	panel.show_selection(QUALITY_RING)
	var base := new_character_with_inventory({})
	var hat_grid: Array[GridItemEntry] = [
		GridItemEntry.create(QUALITY_RING, "warlock_ring", 0, 0, 0),
		GridItemEntry.create(HAT, "gear_head", 1, 0, 0),
	]
	var qualities: Dictionary[String, int] = {QUALITY_RING: TIER.MASTERWORK}
	start_game_with(
		base.with_active_grid(hat_grid).with_quality_data(
			qualities, {} as Dictionary[String, String]
		)
	)

	panel.show_selection(HAT)

	assert_eq(label_text(panel, "NameLabel"), "Helm")
	assert_eq(_quality_lines(panel), [] as Array[String])
	var name_label := panel.get_node("%NameLabel") as Label
	assert_false(name_label.has_theme_color_override(&"font_color"))


## Wie im Infokasten (Daniel 07.12.): Vorne der Wert, der wirkt, in der Klammer der Bereich des
## Wurfs und der Aufschlag der Qualität.
func test_the_rows_in_the_panel_show_the_value_with_quality() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var panel := build_panel()

	panel.show_selection(QUALITY_RING)

	var lines := stat_lines(panel)
	assert_gt(lines.size(), 0, "die gewürfelten Werte des Stücks stehen da")
	if lines.is_empty():
		return
	# 0,024 x 1,5 = 3,6 %; mal 1,2 (Meisterwerk) = 4,32 % → 4,3 %.
	assert_eq(lines[0], "Kritische Trefferchance +4,3 % (T4, 3,6–5,4 · +20 % Qualität)")


## Wie im Infokasten (Daniel 07.12.): Im Rahmen rechnet die Zeile den Rahmen ein und nennt ihn.
## Handschuhe (2x2) bei (1,1) ganz im Kupfernen Keilrahmen bei (0,0), Typ Blutrausch (+15 % auf
## Lebensraub und Angriffsschaden, Fläche nicht voll). Grundwert Angriffsschaden T1 mit Wurf 0:
## 0,12 x 1,5 = 0,18; Meisterwerk 0,18 x 1,2 x 1,15 = 0,2484 → 24,8 %; Bereich „18–23“ (siehe
## test_item_frame_affix_rows.gd).
func test_the_rows_in_the_panel_name_the_frame() -> void:
	var panel := _select_gloves_in_the_frame()

	assert_eq(
		stat_lines(panel),
		["Angriffsschaden +0,25 (T1, 0,18–0,23 · +20 % Qualität · +15 % Rahmen)"] as Array[String]
	)


## Zieht man die gewählten Handschuhe aus dem Rahmen, liest das Fenster neu (`grid_changed`): kein
## Rahmen mehr in der Zeile, 0,18 x 1,2 = 0,216 → 21,6 %.
func test_the_rows_drop_the_frame_when_the_piece_leaves_it() -> void:
	var panel := _select_gloves_in_the_frame()

	var outcome := GameState.move_grid_item(
		GridMove.create("gloves-1", GridLayouts.GridName.ACTIVE, GridPlacement.create(5, 3, 0))
	)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(
		stat_lines(panel),
		["Angriffsschaden +0,22 (T1, 0,18–0,23 · +20 % Qualität)"] as Array[String]
	)


## Meisterwerk-Handschuhe im Keilrahmen (Typ Blutrausch), im Detail-Fenster gewählt.
func _select_gloves_in_the_frame() -> ItemDetailPanel:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = [
		GridItemEntry.create("frame-1", "copper_wedge_frame", 0, 0, 0),
		GridItemEntry.create("gloves-1", "gear_hands", 1, 1, 0),
	]
	var qualities: Dictionary[String, int] = {"gloves-1": TIER.MASTERWORK}
	var frame_types: Dictionary[String, String] = {"frame-1": "blutrausch"}
	start_game_with(
		SaveFixture.with_affixes(
			(
				base
				. with_active_grid(active)
				. with_quality_data(qualities, {} as Dictionary[String, String])
				. with_meta_progression(base.meta_progression.with_frame_types(frame_types))
			),
			"gloves-1",
			SaveFixture.rolled_piece(&"attack_damage", 1, 0.0)
		)
	)
	var panel := build_panel()
	panel.show_selection("gloves-1")
	return panel
