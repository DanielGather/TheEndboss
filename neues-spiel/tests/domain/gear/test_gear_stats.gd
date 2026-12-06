extends GutTest
## Die Rechnung liest die gewürfelten Werte eines Stücks (PRD Item-Affixe 4.9): Grundwert und
## Charakterwert-Affixe zählen wie die festen Werte eines Teils, mal Qualität, mal Rahmen. Dazu die
## gespeicherte Sockelzahl statt der Regel aus der Qualität.
##
## Erwartete Werte aus der Config, von Hand: Leben T6 = 6 bis 15, als Grundwert mal 1,5, Schritt 1:
## Wurf 0,5 → 10,5 × 1,5 = 15,75 → 16. Barriere T6 = 4 bis 10: Wurf 0 → 4. Frostschaden ist kein
## Charakterwert und zählt hier nicht. Qualität Gut = +5 %.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CLOSE_ENOUGH: float = 0.0001
const HELM: String = "loot-0"

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _piece(socket_count: int = 0) -> ItemAffixes:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"barrier", 6, 0.0), RolledAffix.create(&"frost_damage", 5, 0.25)
	]
	return ItemAffixes.create(RolledAffix.create(&"life", 6, 0.5), affixes, socket_count, "crypt")


func _store(socket_count: int = 0) -> GearAffixStore:
	return GearAffixStore.create_empty().with_piece(HELM, _piece(socket_count))


func _grid() -> Array[GridItemEntry]:
	return [GridItemEntry.create(HELM, "gear_head", 0, 0, 0)] as Array[GridItemEntry]


func _final(qualities: Dictionary[String, int], gear: GearAffixStore) -> FinalStats:
	return CharacterStats.compute_final_stats(
		_grid(), {}, content, qualities, null, null, {}, {}, 0, null, gear
	)


func test_base_value_and_stat_affixes_of_a_piece_count_towards_the_final_stats() -> void:
	var stats := _final({}, _store())

	var life := Stats.StatKey.MAX_HP
	var barrier := Stats.StatKey.BARRIER
	assert_almost_eq(stats.get_breakdown(life).flat_bonus, 16.0, CLOSE_ENOUGH)
	assert_almost_eq(stats.get_breakdown(barrier).flat_bonus, 4.0, CLOSE_ENOUGH)


func test_the_quality_of_the_piece_scales_its_rolled_values() -> void:
	var good: Dictionary[String, int] = {HELM: ItemQuality.Tier.GOOD}

	var stats := _final(good, _store())

	var life := Stats.StatKey.MAX_HP
	assert_almost_eq(stats.get_breakdown(life).flat_bonus, 16.0 * 1.05, CLOSE_ENOUGH)


func test_a_piece_without_rolled_values_gives_nothing() -> void:
	var life := Stats.StatKey.MAX_HP

	assert_eq(_final({}, GearAffixStore.create_empty()).get_breakdown(life).flat_bonus, 0.0)
	assert_eq(_final({}, null).get_breakdown(life).flat_bonus, 0.0)


func test_the_values_shown_at_the_item_are_the_ones_that_count() -> void:
	var shown := CharacterStats.compute_item_stats(
		"gear_head", 0, content, null, 1.05, null, _piece()
	)

	assert_almost_eq(shown.get_value(Stats.StatKey.MAX_HP), 16.0 * 1.05, CLOSE_ENOUGH)
	assert_almost_eq(shown.get_value(Stats.StatKey.BARRIER), 4.0 * 1.05, CLOSE_ENOUGH)


func test_a_rolled_piece_has_its_stored_number_of_sockets() -> void:
	var helm := content.get_item("gear_head")
	var relics := RelicHoldings.create_empty()

	for stored: int in [0, 1, 2]:
		var sockets := ItemSockets.of(
			HELM, helm, ItemQuality.Tier.MASTERWORK, relics, content, 0, _store(stored)
		)
		assert_eq(sockets.count, stored, "gespeichert %d" % stored)


func test_the_stored_number_is_capped_and_other_items_keep_the_old_rule() -> void:
	var helm := content.get_item("gear_head")
	var relics := RelicHoldings.create_empty()
	var by_rule := ItemSockets.of("other-1", helm, ItemQuality.Tier.NORMAL, relics, content).count

	var capped := ItemSockets.of(
		HELM, helm, ItemQuality.Tier.NORMAL, relics, content, 0, _store(99)
	)
	var other := ItemSockets.of(
		"other-1", helm, ItemQuality.Tier.NORMAL, relics, content, 0, _store(2)
	)

	assert_eq(capped.count, content.socket_config.max_sockets)
	assert_eq(other.count, by_rule)
