extends GutTest

# Die Quelle eines Treffers im Damage-Meter (PRD Damage-Meter A1, Etappe 1): Zeile und Teil, leere
# IDs abgelehnt, die IDs der Start-Zauber und vorhandener Quellen wie im Spielcode, jede Fähigkeit
# des Dungeons hat eine Zeile. Ein Treffer trägt von sich aus keine Quelle („Sonstiges“).


func test_create_keeps_owner_and_part() -> void:
	var source := DamageMeterSource.create(
		DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_SPLASH
	)

	assert_eq(source.owner_id, &"fireball")
	assert_eq(source.part_id, &"splash")


func test_create_rejects_an_empty_owner_or_part() -> void:
	assert_null(DamageMeterSource.create(&"", DamageMeterSource.PART_DIRECT))
	assert_null(DamageMeterSource.create(DamageMeterSource.OWNER_FIREBALL, &""))


func test_with_part_keeps_the_owner_and_leaves_the_original_unchanged() -> void:
	var direct := DamageMeterSource.create(
		DamageMeterSource.OWNER_FIREWAVE, DamageMeterSource.PART_DIRECT
	)

	var burn := direct.with_part(DamageMeterSource.PART_BURN)

	assert_eq(burn.owner_id, DamageMeterSource.OWNER_FIREWAVE)
	assert_eq(burn.part_id, DamageMeterSource.PART_BURN)
	assert_eq(direct.part_id, DamageMeterSource.PART_DIRECT)


func test_start_spell_owners_are_the_hit_sources_of_their_spells() -> void:
	for ability_id: DungeonAbility.Id in DungeonAbility.START_SPELL_SOURCES:
		var source_id := DungeonAbility.get_source_id(ability_id)
		assert_eq(DamageMeterSource.owner_of_ability(ability_id), source_id)
		assert_true(DamageMeterSource.ALL_OWNERS.has(source_id), str(source_id))


func test_every_dungeon_ability_has_an_owner() -> void:
	for ability_id: int in DungeonAbility.Id.values():
		var owner_id := DamageMeterSource.owner_of_ability(ability_id)
		assert_true(DamageMeterSource.ALL_OWNERS.has(owner_id), str(owner_id))
	assert_eq(
		DamageMeterSource.owner_of_ability(DungeonAbility.Id.FLAME_CLOAK),
		DamageMeterSource.OWNER_FLAME_CLOAK
	)


func test_independent_owners_keep_the_sources_the_code_already_uses() -> void:
	assert_eq(DamageMeterSource.OWNER_VULCAN_HEART, VulcanHeart.SOURCE)
	assert_eq(DamageMeterSource.OWNER_ASH_CROWN, AshFields.SOURCE)
	assert_eq(DamageMeterSource.OWNER_DEATH_SPARK, AbilityHit.SOURCE_DEATH_SPARK)
	assert_eq(DamageMeterSource.OWNER_STORM_CELL, AbilityHit.SOURCE_STORM_CELL)
	assert_eq(DamageMeterSource.PART_REVERB, AbilityHit.SOURCE_REVERB)


func test_all_ids_are_unique_and_not_empty() -> void:
	for ids: Array[StringName] in [DamageMeterSource.ALL_OWNERS, DamageMeterSource.ALL_PARTS]:
		var seen: Dictionary[StringName, bool] = {}
		for id in ids:
			assert_false(id.is_empty())
			assert_false(seen.has(id), "doppelt: %s" % id)
			seen[id] = true


func test_a_new_hit_carries_no_meter_source() -> void:
	var hit := AbilityHit.create("1", 10.0, true)

	assert_null(hit.meter_source)
