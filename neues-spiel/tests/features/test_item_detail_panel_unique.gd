extends ItemDetailPanelTestCase

# Item-Umbau Teil 3, Etappe 4 (PRD Boss-Ressourcen und Unikate 5.1): Ein Unikat im Detail-Fenster
# zeigt Name in der Farbe der Seltenheit, Effekt und roten Preis; Verkaufen und Einschmelzen fragen
# mit einer eigenen Warnung nach. Der Glutträger (Gut) liegt im Lager.

const BEARER: String = "bearer-1"
const WARNING: String = (
	"Achtung, Unikat: Ein solches Stück fällt nur selten "
	+ "und nur bei einem Boss mit mehreren Bedingungen."
)


func _build_with_bearer() -> ItemDetailPanel:
	start_with_hat()
	var values := SaveFixture.rolled_piece(&"life", 3, 0.5, [], 0, "warlock")
	var save := SaveFixture.with_gear_piece(
		GameState.save_data, BEARER, "unique_ember_bearer", values, false, game_content
	)
	var qualities: Dictionary[String, int] = {BEARER: ItemQuality.Tier.GOOD}
	start_game_with(save.with_quality_data(qualities, {} as Dictionary[String, String]))
	var panel := build_panel()
	panel.show_selection(BEARER)
	return panel


func _quality_line(panel: ItemDetailPanel, line_index: int) -> Label:
	return panel.find_child("QualityLine%d" % line_index, true, false) as Label


func test_the_unique_shows_its_effect_and_its_price_in_red() -> void:
	var panel := _build_with_bearer()

	assert_eq(label_text(panel, "NameLabel"), "Glutträger (Gut)")
	assert_eq(_quality_line(panel, 0).text, "Qualität: Gut (+5 %)")
	assert_string_starts_with(_quality_line(panel, 1).text, "Effekt: +40 % Radius")
	assert_string_starts_with(_quality_line(panel, 2).text, "Preis: Du brennst")
	assert_eq(_quality_line(panel, 2).theme_type_variation, &"DangerLabel")


func test_selling_and_salvaging_warn_about_the_unique() -> void:
	var panel := _build_with_bearer()

	(panel.get_node("%SellButton") as Button).pressed.emit()
	assert_string_contains(label_text(panel, "ConfirmSaleLabel"), WARNING)

	(panel.get_node("%SalvageButton") as Button).pressed.emit()
	assert_string_contains(label_text(panel, "ConfirmSalvageLabel"), WARNING)
	assert_string_contains(label_text(panel, "ConfirmSalvageLabel"), "Glorreiche Essenz")
