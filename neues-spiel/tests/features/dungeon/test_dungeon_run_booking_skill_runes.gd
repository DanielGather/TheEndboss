extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.7, Etappe 3): Der erste Abschluss des Friedhofs auf
# Stufe 5 legt die Fertigkeits-Rune Glutgeister ab, der Ergebnis-Bildschirm nennt sie; niedrigere
# Stufen geben sie nicht. Echter Friedhof aus dem Inhalt.

const ITEM: String = "skill_rune_ember_spirits"


func _book(graveyard: DungeonDef, tier: int) -> CombatRunReports:
	var result := DungeonRunResult.create(DungeonRun.Ending.COMPLETED, 60.0, 1, 0, 0.0, {})
	return DungeonRunBooking.book(
		result,
		graveyard,
		tier,
		true,
		PityState.create(game_content.dungeon.pity_rules),
		TreasureGoblinStats.create()
	)


func test_clearing_tier_5_of_the_graveyard_gives_the_ember_spirits_once() -> void:
	var graveyard := game_content.dungeon.get_dungeon("graveyard")
	assert_true(graveyard.has_tier(5), "Stufe 5 gibt es")

	for tier in range(graveyard.min_tier, 5):
		assert_false(_book(graveyard, tier).unlock_hint.contains("Glutgeister"), "Stufe %d" % tier)
		assert_eq(GameState.save_data.holdings.count_of(ITEM), 0, "Stufe %d" % tier)
	var reports := _book(graveyard, 5)
	var again := _book(graveyard, 5)

	assert_eq(GameState.save_data.holdings.count_of(ITEM), 1)
	assert_string_contains(reports.unlock_hint, "Glutgeister")
	assert_false(again.unlock_hint.contains("Glutgeister"), "nie doppelt")
