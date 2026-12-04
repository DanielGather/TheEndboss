extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.2, Etappe 6): Reine Lehre zählt die freien Plätze für
# Unterstützungs-Runen im Stab. Eine Rune, die nicht passt, belegt ihren Platz.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _loadout(runes: Array) -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(StringName(runes[slot_index]), 1)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func test_an_empty_staff_has_all_slots_free() -> void:
	assert_eq(_loadout([]).get_empty_support_slot_count(), 3)


func test_every_rune_takes_its_slot_even_one_that_does_not_fit() -> void:
	# Verzweigung ist eine Ketten-Rune und passt nicht zum Feuerball.
	var loadout := _loadout(["pierce", "branching"])

	assert_false(loadout.runes[1].is_active)
	assert_eq(loadout.get_empty_support_slot_count(), 1)
