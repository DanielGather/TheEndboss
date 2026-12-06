extends GutTest

# Neu (PRD Damage-Meter A6, Etappe 6): Die Auswertung zeigt bei einer Karten-Fähigkeit die erreichte
# Stufe und die Wandlung. Eine gewählte Karte merkt sich deshalb, welche Zeile des Meters sie
# freischaltet und welche Karte sie als Wandlung umbaut; `DamageMeterCardProgress` liest daraus
# Stufe und Wandlung einer Zeile.


func _unlock(option_id: String, unlockable: UnlockAbilityEffect.Unlockable) -> AbilityUpgradeOption:
	var effect := UnlockAbilityEffect.new()
	effect.ability = unlockable
	var option := AbilityUpgradeOption.new()
	option.id = option_id
	option.label = option_id
	option.effect = effect
	return option


func _transformation(option_id: String, base_id: String, label: String) -> AbilityUpgradeOption:
	var option := AbilityUpgradeOption.new()
	option.id = option_id
	option.label = label
	option.rarity = UpgradeRarity.Rarity.TRANSFORMATION
	option.transforms_option_id = base_id
	option.effect = DamageBonusEffect.new()
	return option


func _picks(entries: Array) -> Array[DamageMeterCardPick]:
	var picks: Array[DamageMeterCardPick] = []
	for entry: Array in entries:
		picks.append(DamageMeterCardPick.create(entry[0] as AbilityUpgradeOption, entry[1], 0.0))
	return picks


func test_a_pick_knows_the_row_it_unlocks() -> void:
	var cloak := DamageMeterCardPick.create(
		_unlock("flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK), 1, 0.0
	)
	var storm := DamageMeterCardPick.create(
		_unlock("fusion_firestorm", UnlockAbilityEffect.Unlockable.FIRESTORM), 1, 0.0
	)

	assert_eq(cloak.granted_owner_id, DamageMeterSource.OWNER_FLAME_CLOAK)
	assert_eq(storm.granted_owner_id, DamageMeterSource.OWNER_FIRESTORM)
	assert_eq(cloak.transforms_option_id, "")


func test_a_pick_without_unlock_or_effect_unlocks_no_row() -> void:
	var bonus := AbilityUpgradeOption.new()
	bonus.id = "glowing_power"
	bonus.effect = DamageBonusEffect.new()
	var bare := AbilityUpgradeOption.new()
	bare.id = "bare"

	assert_eq(DamageMeterCardPick.create(bonus, 1, 0.0).granted_owner_id, &"")
	assert_eq(DamageMeterCardPick.create(bare, 1, 0.0).granted_owner_id, &"")


func test_a_transformation_remembers_the_card_it_rebuilds() -> void:
	var pick := DamageMeterCardPick.create(
		_transformation("cloak_corpse", "flame_cloak", "Leichenzünder"), 1, 0.0
	)

	assert_eq(pick.transforms_option_id, "flame_cloak")
	assert_eq(pick.granted_owner_id, &"", "eine Wandlung schaltet keine Zeile frei")


func test_the_level_is_the_highest_stage_of_the_unlocking_card() -> void:
	var cloak := _unlock("flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK)
	var wave := _unlock("fire_wave", UnlockAbilityEffect.Unlockable.FIREWAVE)
	var picks := _picks([[cloak, 1], [wave, 1], [cloak, 2], [cloak, 3]])

	assert_eq(DamageMeterCardProgress.get_level(picks, DamageMeterSource.OWNER_FLAME_CLOAK), 3)
	assert_eq(DamageMeterCardProgress.get_level(picks, DamageMeterSource.OWNER_FIREWAVE), 1)
	assert_eq(DamageMeterCardProgress.get_level(picks, DamageMeterSource.OWNER_FIREBALL), 0)


func test_the_transformation_belongs_to_the_card_it_rebuilds() -> void:
	var cloak := _unlock("flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK)
	var wave := _unlock("fire_wave", UnlockAbilityEffect.Unlockable.FIREWAVE)
	var corpse := _transformation("cloak_corpse", "flame_cloak", "Leichenzünder")
	var picks := _picks([[cloak, 1], [wave, 1], [corpse, 1]])

	var found := DamageMeterCardProgress.get_transformation(
		picks, DamageMeterSource.OWNER_FLAME_CLOAK
	)
	assert_not_null(found)
	assert_eq(found.label, "Leichenzünder")
	assert_null(DamageMeterCardProgress.get_transformation(picks, DamageMeterSource.OWNER_FIREWAVE))


func test_without_picks_there_is_no_level_and_no_transformation() -> void:
	var picks: Array[DamageMeterCardPick] = []

	assert_eq(DamageMeterCardProgress.get_level(picks, DamageMeterSource.OWNER_FIREWAVE), 0)
	assert_null(DamageMeterCardProgress.get_transformation(picks, DamageMeterSource.OWNER_FIREWAVE))


func test_the_real_transformations_rebuild_cards_that_unlock_a_row() -> void:
	# Die echten Wandlungen bauen Karten um, die eine Zeile freischalten (Feuerwelle, Flammenmantel,
	# Meteorschauer); sonst fände die Auswertung ihre Wandlung nie.
	var content := load("res://src/config/game_content.tres") as GameContent
	var options := content.dungeon.abilities.upgrades
	var granted_by_id: Dictionary[String, StringName] = {}
	for option in options:
		granted_by_id[option.id] = DamageMeterCardPick.create(option, 1, 0.0).granted_owner_id
	var transformation_count := 0
	for option in options:
		if not option.is_transformation():
			continue
		transformation_count += 1
		assert_ne(granted_by_id.get(option.transforms_option_id, &""), &"", option.id)
	assert_gt(transformation_count, 0)
