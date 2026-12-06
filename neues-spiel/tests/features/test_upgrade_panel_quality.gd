extends UpgradePanelTestCase

# Neu, ohne TS-Vorlage (Wunsch von Daniel, Etappe 4): Wählt man ein Item per Rechtsklick, zeigt das
# Verbessern-Fenster auch seine Qualität, nicht nur der Infokasten beim Drüberfahren: Name mit Stufe
# in der Farbe der Stufe, die Zeile "Qualität: ..." und bei einem Kunstwerk den Effekt mit
# Erklärung. Die Werte dort schließen die Qualität ein (siehe test_character_stats_quality.gd).
# Der Ring ist ein Warlock-Ring (er hat Upgrade-Schritte, je +5 %) mit `ring_values`: Krit-Chance
# 0,024 * 1,5 = 0,036.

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
			base.with_active_grid(active).with_quality_data(qualities, effects, {}),
			QUALITY_RING,
			ring_values()
		)
	)


func _quality_lines(panel: UpgradePanel) -> Array[String]:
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
			qualities, {} as Dictionary[String, String], {}
		)
	)

	panel.show_selection(HAT)

	assert_eq(label_text(panel, "NameLabel"), "Helm")
	assert_eq(_quality_lines(panel), [] as Array[String])
	var name_label := panel.get_node("%NameLabel") as Label
	assert_false(name_label.has_theme_color_override(&"font_color"))


func test_the_values_in_the_panel_include_the_quality() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var panel := build_panel()

	panel.show_selection(QUALITY_RING)

	var lines := stat_lines(panel)
	assert_gt(lines.size(), 0, "die gewürfelten Werte des Stücks stehen da")
	if lines.is_empty():
		return
	var first_line := lines[0]
	# Jetzt: 0,036 x 1,2 (Meisterwerk) = 0,0432; nächste Stufe +5 %: 0,036 x 1,2 x 1,05 = 0,04536.
	assert_string_contains(first_line, "Kritische Trefferchance")
	assert_string_contains(first_line, Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.0432))
	assert_string_contains(first_line, Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.04536))
