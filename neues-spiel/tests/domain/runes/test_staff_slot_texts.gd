extends GutTest

# Neu (Wunsch von Daniel, 05.12.2026): Die Zeile mit den Runenplätzen eines Stabs passt zur Zahl:
# der Lehrlingsstab hat einen Platz („1 Unterstützungs-Rune“), der Resonanzstab zwei.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _slots(item_id: String) -> String:
	var staff := _content.get_item(item_id) as StaffItemDef
	return StaffTexts.describe_slots(staff, ItemQuality.Tier.NORMAL, _content.staff_config)


func test_one_slot_is_singular_and_two_are_plural() -> void:
	assert_eq(_slots("novice_staff"), "Runenplätze: 1 Fertigkeits-Rune, 1 Unterstützungs-Rune")
	assert_eq(
		_slots("iron_staff_resonance"), "Runenplätze: 1 Fertigkeits-Rune, 2 Unterstützungs-Runen"
	)


func test_the_staff_box_of_the_rune_window_says_the_same() -> void:
	var staff := _content.get_item("novice_staff") as StaffItemDef
	var lines := RuneTexts.build_staff_lines(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(), _content, _content.runes.ui
	)

	assert_has(lines, "Runenplätze: 1 Fertigkeits-Rune, 1 Unterstützungs-Rune")
