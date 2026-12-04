extends GutTest

# Zu `DungeonAbilityId` (abilityUpgradeTypes.ts) und `getActiveDungeonAbilityId` (activeAbility.ts,
# TheIdle) gibt es in der Referenz keinen Test; beide Tests sind neu. Die IDs sind hier ein Enum
# statt Texten (Regel 4); die Basis-Fähigkeit ist der Feuerball.


func test_there_are_five_abilities_the_fire_storm_is_the_fusion() -> void:
	assert_eq(DungeonAbility.Id.size(), 7)


func test_the_base_ability_is_the_fireball() -> void:
	assert_eq(DungeonAbility.BASE_ABILITY, DungeonAbility.Id.FIREBALL)


func test_only_the_fireball_can_be_the_start_spell_so_far() -> void:
	# Neu (PRD Kettenblitz 4.1): Kettenblitz und Pulsschlag kommen in den Etappen 3 und 4 dazu.
	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_eq(
			DungeonAbility.can_be_start_spell(ability_id),
			ability_id == DungeonAbility.Id.FIREBALL,
			DungeonAbility.get_key_name(ability_id)
		)


func test_key_names_are_the_names_of_the_enum_values() -> void:
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FIREBALL), "FIREBALL")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FIREWAVE), "FIREWAVE")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.FLAME_CLOAK), "FLAME_CLOAK")
	assert_eq(DungeonAbility.get_key_name(DungeonAbility.Id.METEOR_SHOWER), "METEOR_SHOWER")
