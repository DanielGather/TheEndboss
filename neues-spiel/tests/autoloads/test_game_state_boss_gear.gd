extends UiStateTestCase
## Das gewählte Boss-Teil kommt mit genau den gezeigten Werten ins Lager (PRD Item-Affixe,
## Akzeptanzkriterium 8): Qualität, Kunstwerk-Effekt und gewürfelte Werte des Angebots stehen an der
## Instanz `boss-loot-<n>`; der Zähler der Dungeon-Funde (`loot-<n>`) bewegt sich nicht.


func _ring() -> GearDrop:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"fire_damage", 4, 0.25), RolledAffix.create(&"crit_chance", 5, 0.75)
	]
	return GearDrop.create(
		"warlock_ring",
		ItemQuality.Tier.FINE,
		"",
		ItemAffixes.create(RolledAffix.create(&"attack_damage", 4, 0.5), affixes, 2, "warlock")
	)


func test_the_claimed_piece_has_the_values_of_the_offer() -> void:
	start_game_with(SaveData.create_new(game_content))
	var drop := _ring()

	var outcome := GameState.claim_boss_loot("warlock", "warlock_ring", drop.quality, drop)

	assert_true(outcome.is_ok, outcome.message)
	var save_data := GameState.save_data
	assert_eq(save_data.holdings.find_container_id("boss-loot-0"), ContainerIds.STORAGE)
	assert_eq(save_data.item_qualities.get("boss-loot-0"), ItemQuality.Tier.FINE)
	var piece := save_data.meta_progression.gear.get_affixes("boss-loot-0")
	assert_not_null(piece)
	if piece == null:
		return
	assert_eq(piece.to_dict(), drop.affixes.to_dict())
	assert_eq(save_data.meta_progression.gear.next_number, 0, "kein Dungeon-Fund")
	var reloaded := SaveData.from_dict(SaveFixture.through_json(save_data.to_dict()), game_content)
	assert_true(reloaded.is_ok, reloaded.message)


func test_a_failed_claim_stores_no_values() -> void:
	start_game_with(SaveData.create_new(game_content))

	var outcome := GameState.claim_boss_loot(
		"warlock", "ghost_item", ItemQuality.Tier.FINE, _ring()
	)

	assert_false(outcome.is_ok)
	assert_eq(GameState.save_data.meta_progression.gear.pieces.size(), 0)
