extends ItemGridBoardTestCase

# Neu, ohne TS-Vorlage (Daniel 07.12.): Die Zeile eines Affixes im Infokasten zeigt den Wert, der
# wirkt, mit Qualität UND Rahmen, und nennt den Rahmen in der Klammer. Erwartet von Hand aus den
# Configs: Handschuhe (gear_hands, 2x2) bei (1,1) liegen ganz in der Fläche des Kupfernen
# Keilrahmens bei (0,0) (Bonusfelder (1,1) (2,1) (1,2) (2,2) belegt, 4 / 9, nicht voll). Typ
# Blutrausch verstärkt Lebensraub und Angriffsschaden je um +15 % (zwei Werte, frame_types.tres).
# Grundwert Angriffsschaden T1 mit Wurf 0: 0,12 x 1,5 = 0,18 (Bereich 0,18–0,225, auf 0,01
# gerundet; `get_tier_range` gibt ein Vector2 in einfacher Genauigkeit, 0,15 ist dort 0,1500000060,
# mal 1,5 knapp über 0,225 → „18–23“). Normal: 0,18 x 1,15 = 0,207 → „20,7 %“; Meisterwerk:
# 0,18 x 1,2 x 1,15 = 0,2484 → „24,8 %“.

const TIER := ItemQuality.Tier
const GLOVES: String = "gloves-1"
const FRAME: String = "frame-1"


func _start_with_gloves_in_the_frame(tier: ItemQuality.Tier) -> void:
	var base := new_character_with_inventory({})
	var active: Array[GridItemEntry] = [
		GridItemEntry.create(FRAME, "copper_wedge_frame", 0, 0, 0),
		GridItemEntry.create(GLOVES, "gear_hands", 1, 1, 0),
	]
	var qualities: Dictionary[String, int] = {}
	if tier != TIER.NORMAL:
		qualities[GLOVES] = tier
	var frame_types: Dictionary[String, String] = {FRAME: "blutrausch"}
	start_game_with(
		SaveFixture.with_affixes(
			(
				base
				. with_active_grid(active)
				. with_quality_data(qualities, {} as Dictionary[String, String])
				. with_meta_progression(base.meta_progression.with_frame_types(frame_types))
			),
			GLOVES,
			SaveFixture.rolled_piece(&"attack_damage", 1, 0.0)
		)
	)


func _rows_of(view: GridItemView) -> Array[String]:
	var tooltip := add_child_autofree(view._make_custom_tooltip("")) as ItemTooltip
	return tooltip.get_affix_block().get_row_texts()


func test_the_row_of_framed_gloves_shows_the_value_with_the_frame() -> void:
	_start_with_gloves_in_the_frame(TIER.NORMAL)

	var rows := _rows_of(view_of(build_board(GridLayouts.GridName.ACTIVE), GLOVES))

	assert_eq(rows[0], "Angriffsschaden +0,21 (T1, 0,18–0,23 · +15 % Rahmen)")


func test_the_row_names_quality_and_frame() -> void:
	_start_with_gloves_in_the_frame(TIER.MASTERWORK)

	var rows := _rows_of(view_of(build_board(GridLayouts.GridName.ACTIVE), GLOVES))

	assert_eq(rows[0], "Angriffsschaden +0,25 (T1, 0,18–0,23 · +20 % Qualität · +15 % Rahmen)")


## Die Zeile nennt genau den Beitrag, den das Stück zu den Endwerten leistet.
func test_the_row_value_is_what_the_piece_adds_to_the_final_stats() -> void:
	_start_with_gloves_in_the_frame(TIER.MASTERWORK)
	var board := build_board(GridLayouts.GridName.ACTIVE)
	var view := view_of(board, GLOVES)

	var final_stats := GameState.get_final_stats()

	assert_almost_eq(view.affix_lines[0].value, 0.2484, 0.0001)
	assert_almost_eq(final_stats.attack_damage.flat_bonus, 0.2484, 0.0001)
