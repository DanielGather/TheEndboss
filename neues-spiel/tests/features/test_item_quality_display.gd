extends ItemGridBoardTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.4, Etappe 4): Raster und Infokasten zeigen die
# Qualität. Randfarbe ab Gut (Gold mit Glanz beim Kunstwerk), Name "Ring (Meisterwerk)", die
# Zeile "Qualität: ..." und bei einem Kunstwerk der Effekt mit Erklärung. Die Werte im Infokasten
# schließen die Qualität ein. Erwartet aus Config und PRD (von Hand): Der Ring würfelt
# `_ring_values` (Grundwert Krit-Chance T4 mit Wurf 0: 0,024 * 1,5 = 3,6 %), Meisterwerk x 1,2 =
# 4,32 %; Randfarben Gut 5fd35f, Erlesen 4fa3ff, Meisterwerk 9b6bff, Kunstwerk ffc23d.

const TIER := ItemQuality.Tier
const RING: String = "ring-1"


func _start_with_ring(tier: ItemQuality.Tier, effect_id: String = "") -> void:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = [GridItemEntry.create(RING, "gear_ring", 0, 0, 0)]
	var qualities: Dictionary[String, int] = {}
	if tier != TIER.NORMAL:
		qualities[RING] = tier
	var effects: Dictionary[String, String] = {}
	if not effect_id.is_empty():
		effects[RING] = effect_id
	start_game_with(
		SaveFixture.with_affixes(
			base.with_active_grid(active).with_quality_data(qualities, effects),
			RING,
			_ring_values()
		)
	)


## Die gewürfelten Werte des Rings: nur der Grundwert Krit-Chance T4 mit Wurf 0
## (0,024 * 1,5 = 0,036).
func _ring_values() -> ItemAffixes:
	return SaveFixture.rolled_piece(&"crit_chance", 4, 0.0)


func _tooltip_of(view: GridItemView) -> ItemTooltip:
	var tooltip := view._make_custom_tooltip("") as ItemTooltip
	return add_child_autofree(tooltip) as ItemTooltip


func _all_label_texts(tooltip: ItemTooltip) -> Array[String]:
	var texts: Array[String] = []
	for label in tooltip.find_children("*", "Label", true, false):
		texts.append((label as Label).text)
	return texts


func test_a_normal_ring_keeps_the_normal_border_and_name() -> void:
	_start_with_ring(TIER.NORMAL)
	var view := view_of(build_board(GridLayouts.GridName.ACTIVE), RING)

	assert_null(view.quality_look)
	assert_eq(view.get_tile_border_color(), ui_config.tile_border_color)
	assert_eq((_tooltip_of(view).get_node("%NameLabel") as Label).text, "Ring")


func test_each_quality_draws_its_border_color() -> void:
	var expected_colors: Dictionary[ItemQuality.Tier, String] = {
		TIER.GOOD: "5fd35f", TIER.FINE: "4fa3ff", TIER.MASTERWORK: "9b6bff"
	}
	for tier in expected_colors:
		_start_with_ring(tier)
		var view := view_of(build_board(GridLayouts.GridName.ACTIVE), RING)

		assert_eq(view.get_tile_border_color(), Color(expected_colors[tier]))


func test_an_artwork_draws_a_gold_border_and_has_a_glow() -> void:
	_start_with_ring(TIER.ARTWORK, "ember_core")
	var view := view_of(build_board(GridLayouts.GridName.ACTIVE), RING)

	assert_eq(view.get_tile_border_color(), Color("ffc23d"))
	assert_true(view.quality_look.is_artwork)


func test_hovering_or_selecting_still_wins_over_the_quality_border() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var view := view_of(build_board(GridLayouts.GridName.ACTIVE), RING)

	view.set_selected(true)

	assert_eq(view.get_tile_border_color(), ui_config.selected_border_color)


func test_the_quality_ring_in_the_storage_has_its_border_too() -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = [GridItemEntry.create(RING, "gear_ring", 0, 0, 0)]
	var qualities: Dictionary[String, int] = {RING: TIER.FINE}
	start_game_with(
		base.with_storage_grid(storage).with_quality_data(
			qualities, {} as Dictionary[String, String]
		)
	)

	var view := view_of(build_board(GridLayouts.GridName.STORAGE), RING)

	assert_eq(view.get_tile_border_color(), Color("4fa3ff"))


func test_the_tooltip_names_the_quality_in_the_item_name_and_color() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var tooltip := _tooltip_of(view_of(build_board(GridLayouts.GridName.ACTIVE), RING))

	var name_label := tooltip.get_node("%NameLabel") as Label

	assert_eq(name_label.text, "Ring (Meisterwerk)")
	assert_eq(name_label.get_theme_color(&"font_color"), Color("9b6bff"))


func test_the_tooltip_has_the_quality_line() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var tooltip := _tooltip_of(view_of(build_board(GridLayouts.GridName.ACTIVE), RING))

	assert_has(_all_label_texts(tooltip), "Qualität: Meisterwerk (+20 %)")


## Daniel 07.12.: Der Endwert steht klar im Infokasten. Vorne der Wert mit Qualität, in der Klammer
## Tier, Bereich des Wurfs und der Aufschlag; die Qualitätszeile bleibt.
func test_the_tooltip_rows_show_the_value_with_quality_and_name_the_bonus() -> void:
	_start_with_ring(TIER.MASTERWORK)
	var tooltip := _tooltip_of(view_of(build_board(GridLayouts.GridName.ACTIVE), RING))

	var rows := tooltip.get_affix_block().get_row_texts()

	# 0,024 x 1,5 = 3,6 %; mal 1,2 = 4,32 % → 4,3 %.
	assert_eq(rows[0], "Kritische Trefferchance +4,3 % (T4, 3,6–5,4 · +20 % Qualität)")
	assert_has(_all_label_texts(tooltip), "Qualität: Meisterwerk (+20 %)")


func test_the_tooltip_of_an_artwork_shows_the_effect_name_and_explanation() -> void:
	_start_with_ring(TIER.ARTWORK, "twin_fire")
	var tooltip := _tooltip_of(view_of(build_board(GridLayouts.GridName.ACTIVE), RING))

	var effect := GameState.game_content.artwork_effect_pool.get_effect("twin_fire")
	var texts := _all_label_texts(tooltip)
	assert_has(texts, "Kunstwerk-Effekt: Zwillingsfeuer")
	assert_has(texts, effect.describe())
	assert_has(texts, "Qualität: Kunstwerk (+30 %)")


## Im Rahmen (Daniel 07.12.) rechnet die Zeile auch den Rahmen ein und nennt ihn: Die Fassung hat
## ein Bonusfeld (Mitte), der Ring füllt es, die Fläche ist voll. Typ Präzision verstärkt die
## Krit-Chance um +25 %, mit voller Fläche +10 % dazu = +35 %. 0,036 x 1,2 x 1,35 = 0,05832 → 5,8 %.
func test_with_a_frame_the_row_shows_the_value_with_the_frame() -> void:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = [
		GridItemEntry.create("frame-1", "copper_setting_frame", 0, 0, 0),
		GridItemEntry.create(RING, "gear_ring", 1, 1, 0),
	]
	var qualities: Dictionary[String, int] = {RING: TIER.MASTERWORK}
	var precision: Dictionary[String, String] = {"frame-1": "praezision"}
	start_game_with(
		SaveFixture.with_affixes(
			(
				base
				. with_active_grid(active)
				. with_quality_data(qualities, {} as Dictionary[String, String])
				. with_meta_progression(base.meta_progression.with_frame_types(precision))
			),
			RING,
			_ring_values()
		)
	)
	var tooltip := _tooltip_of(view_of(build_board(GridLayouts.GridName.ACTIVE), RING))

	assert_eq(
		tooltip.get_affix_block().get_row_texts()[0],
		"Kritische Trefferchance +5,8 % (T4, 3,6–5,4 · +20 % Qualität · +35 % Rahmen)"
	)
	assert_has(_all_label_texts(tooltip), "Qualität: Meisterwerk (+20 %)")
