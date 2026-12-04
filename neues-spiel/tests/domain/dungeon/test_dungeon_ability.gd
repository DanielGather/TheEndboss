extends GutTest

# Zu `DungeonAbilityId` (abilityUpgradeTypes.ts) und `getActiveDungeonAbilityId` (activeAbility.ts,
# TheIdle) gibt es in der Referenz keinen Test; beide Tests sind neu. Die IDs sind hier ein Enum
# statt Texten (Regel 4); die Basis-Fähigkeit ist der Feuerball.


func test_there_are_five_abilities_the_fire_storm_is_the_fusion() -> void:
	# Dazu der Kettenblitz als Start-Zauber (PRD Kettenblitz/Pulsschlag, Etappe 3).
	assert_eq(DungeonAbility.Id.size(), 8)


func test_the_base_ability_is_the_fireball() -> void:
	assert_eq(DungeonAbility.BASE_ABILITY, DungeonAbility.Id.FIREBALL)


func test_only_fireball_and_chain_lightning_can_be_the_start_spell_so_far() -> void:
	# Neu (PRD Kettenblitz 4.1): der Kettenblitz seit Etappe 3, der Pulsschlag kommt in Etappe 4.
	var start_spells: Array[DungeonAbility.Id] = [
		DungeonAbility.Id.FIREBALL, DungeonAbility.Id.CHAIN_LIGHTNING
	]
	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_eq(
			DungeonAbility.can_be_start_spell(ability_id),
			start_spells.has(ability_id),
			DungeonAbility.get_key_name(ability_id)
		)


func test_each_start_spell_has_its_own_source() -> void:
	assert_eq(DungeonAbility.get_source_id(DungeonAbility.Id.FIREBALL), AbilityHit.SOURCE_FIREBALL)
	assert_eq(
		DungeonAbility.get_source_id(DungeonAbility.Id.CHAIN_LIGHTNING),
		AbilityHit.SOURCE_CHAIN_LIGHTNING
	)
	assert_eq(DungeonAbility.get_source_id(DungeonAbility.Id.FIREWAVE), &"")


func test_key_names_are_the_names_of_the_enum_values() -> void:
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FIREBALL), "FIREBALL")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FIREWAVE), "FIREWAVE")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FLAME_CLOAK), "FLAME_CLOAK")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.METEOR_SHOWER), "METEOR_SHOWER")
