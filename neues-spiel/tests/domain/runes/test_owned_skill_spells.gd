extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.3, Zauberbund): Die Zauber aller besessenen
# Fertigkeits-Runen, im Stab und im Lager, je einmal, in der Reihenfolge des Katalogs.

const STAFF_ID: String = "staff-1"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func test_the_owned_skill_spells_come_from_staff_and_storage() -> void:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create(STAFF_ID, "iron_staff_volley", 0, 0, 0)
	]
	var runes: Dictionary[String, int] = {"skill_rune_pulse": 2}
	var holdings := SaveFixture.holdings_with(runes, _content, ItemHoldings.create([], storage))
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF_ID: StaffRuneSet.create(&"chain_lightning", no_supports)
	}

	var spells := RuneSocketing.list_owned_skill_spells(
		holdings, StaffRunes.create(rune_sets), _content
	)

	assert_eq(
		spells,
		[DungeonAbility.Id.CHAIN_LIGHTNING, DungeonAbility.Id.PULSE] as Array[DungeonAbility.Id]
	)
