extends DungeonWorldTestCase

# PRD_Verbrauchsgueter_Verbannen 5 in der Welt: Mit einer Verbannung (Bannsiegel) hat jede Karte des
# Level-ups den Knopf „Verbannen“; verbannt wird nur diese Karte ersetzt, der Zähler sinkt, die
# Liste nennt sie, und sie taucht im Lauf nie wieder auf. Ohne Verbannung fehlt der Knopf.


func before_each() -> void:
	super.before_each()
	without_waves()


func _overlay_of(world: DungeonWorld) -> LevelUpOverlay:
	return world.get_node("%LevelUpOverlay") as LevelUpOverlay


func _offered_ids(world: DungeonWorld) -> Array[String]:
	var ids: Array[String] = []
	for option in world.get_offered_choices():
		ids.append(option.id)
	return ids


func _world_with_level_up(banishes: int) -> DungeonWorld:
	var world := build_world()
	world.get_run().get_leveling().get_upgrades().extra_banishes = banishes
	world.gain_xp(10)
	_overlay_of(world).advance(10000.0)
	return world


func test_without_banishes_the_cards_have_no_banish_button() -> void:
	var world := _world_with_level_up(0)

	for card in _overlay_of(world).get_cards():
		assert_false(card.is_banish_shown())


func test_banishing_replaces_only_that_card_and_lists_it() -> void:
	var world := _world_with_level_up(1)
	var before := _offered_ids(world)
	var overlay := _overlay_of(world)
	assert_true(overlay.get_cards()[0].is_banish_shown())

	overlay.get_cards()[0].banish_requested.emit(before[0])

	var after := _offered_ids(world)
	assert_eq(after.size(), before.size())
	assert_does_not_have(after, before[0])
	assert_eq(after.slice(1), before.slice(1), "die anderen bleiben")
	var banished_name := game_content.dungeon.abilities.get_upgrade(before[0]).label
	assert_eq(overlay.get_banished_text(), "Verbannt: %s" % banished_name)
	assert_false(overlay.get_cards()[1].is_banish_shown(), "keine Verbannung mehr übrig")
	assert_true(world.get_run().get_leveling().get_upgrades().is_banished(before[0]))
