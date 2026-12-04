extends GutTest

# Zu `DungeonAbilityId` (abilityUpgradeTypes.ts) und `getActiveDungeonAbilityId` (activeAbility.ts,
# TheIdle) gibt es in der Referenz keinen Test; beide Tests sind neu. Die IDs sind hier ein Enum
# statt Texten (Regel 4); die Basis-Fähigkeit ist der Feuerball.


func test_there_are_five_abilities_the_fire_storm_is_the_fusion() -> void:
	# Dazu Kettenblitz und Pulsschlag als Start-Zauber (PRD Kettenblitz/Pulsschlag, Etappen 3 und 4).
	assert_eq(DungeonAbility.Id.size(), 13)


func test_the_base_ability_is_the_fireball() -> void:
	assert_eq(DungeonAbility.BASE_ABILITY, DungeonAbility.Id.FIREBALL)


func test_fireball_chain_lightning_pulse_and_frost_lance_can_be_the_start_spell() -> void:
	# Neu (PRD Kettenblitz 4.1): der Kettenblitz seit Etappe 3, der Pulsschlag seit Etappe 4; die
	# Frostlanze seit PRD Zauber, Auslöser, Runenwörter 4.1 (Etappe 1).
	var start_spells: Array[DungeonAbility.Id] = [
		DungeonAbility.Id.FIREBALL,
		DungeonAbility.Id.CHAIN_LIGHTNING,
		DungeonAbility.Id.PULSE,
		DungeonAbility.Id.FROST_LANCE,
		DungeonAbility.Id.EMBER_BEAM,
		DungeonAbility.Id.EMBER_SPIRITS,
		DungeonAbility.Id.RUNE_MINE,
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
	assert_eq(DungeonAbility.get_source_id(DungeonAbility.Id.PULSE), AbilityHit.SOURCE_PULSE)
	assert_eq(DungeonAbility.get_source_id(DungeonAbility.Id.FIREWAVE), &"")


func test_key_names_are_the_names_of_the_enum_values() -> void:
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FIREBALL), "FIREBALL")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FIREWAVE), "FIREWAVE")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FLAME_CLOAK), "FLAME_CLOAK")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.METEOR_SHOWER), "METEOR_SHOWER")
