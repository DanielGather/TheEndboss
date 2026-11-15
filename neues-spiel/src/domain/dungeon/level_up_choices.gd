class_name LevelUpChoices
extends RefCounted
## Die Filter vor der Level-up-Auswahl: der Dev-Filter (`filterDisabledAbilityOptions` in
## selectLevelUpChoices.ts in TheIdle) und die Talent-Voraussetzung der Meisterkarten (neu). Die
## Ziehung selbst macht seit dem Upgrade-System der `UpgradeRoller`.


## Dev-Feature (`dungeon-dev.config.ts`): filtert Optionen heraus, deren Fähigkeit abgeschaltet
## wurde, sowohl Optionen, die ausdrücklich für diese Fähigkeit gelten, als auch
## Freischalt-Optionen, die eine abgeschaltete Fähigkeit erst freischalten würden. Reihenfolge und
## Eingabe bleiben erhalten.
static func filter_disabled_ability_options(
	all_options: Array[AbilityUpgradeOption], disabled_ability_ids: Array[DungeonAbility.Id]
) -> Array[AbilityUpgradeOption]:
	var remaining_options: Array[AbilityUpgradeOption] = []
	for option in all_options:
		if not _is_disabled(option, disabled_ability_ids):
			remaining_options.append(option)
	return remaining_options


static func _is_disabled(
	option: AbilityUpgradeOption, disabled_ability_ids: Array[DungeonAbility.Id]
) -> bool:
	for disabled_ability_id in disabled_ability_ids:
		if option.is_scoped_to(disabled_ability_id) or option.effect.unlocks(disabled_ability_id):
			return true
	return false


## Lässt nur Optionen übrig, deren Talent-Knoten alle gewählt sind (`required_mastery_nodes`, PRD
## Feuerball-Talentbaum 4.4: ein zusätzliches Kriterium der Ziehbarkeit, keine zweite Ziehung).
## Reihenfolge und Eingabe bleiben erhalten.
static func filter_by_mastery(
	all_options: Array[AbilityUpgradeOption], chosen_node_ids: Array[StringName]
) -> Array[AbilityUpgradeOption]:
	return all_options.filter(
		func(option: AbilityUpgradeOption) -> bool:
			return option.is_unlocked_by_mastery(chosen_node_ids)
	)


## Alle Filter eines Level-ups im Lauf hintereinander: abgeschaltete Fähigkeiten (Dev), die
## Talent-Voraussetzung und, mit dem Dev-Schalter `only_special`, nur besondere Seltenheiten.
## Reihenfolge und Eingabe bleiben erhalten.
static func filter_for_run(
	all_options: Array[AbilityUpgradeOption],
	disabled_ability_ids: Array[DungeonAbility.Id],
	chosen_node_ids: Array[StringName],
	only_special: bool
) -> Array[AbilityUpgradeOption]:
	var options := filter_by_mastery(
		filter_disabled_ability_options(all_options, disabled_ability_ids), chosen_node_ids
	)
	if not only_special:
		return options
	return options.filter(
		func(option: AbilityUpgradeOption) -> bool: return UpgradeRarity.is_special(option.rarity)
	)


## Die Meisterkarten (Optionen mit Talent-Voraussetzung), deren Talente alle gewählt sind: die
## Karten, die das Talent in den Level-up-Pool bringt.
static func find_master_cards(
	all_options: Array[AbilityUpgradeOption], chosen_node_ids: Array[StringName]
) -> Array[AbilityUpgradeOption]:
	return all_options.filter(
		func(option: AbilityUpgradeOption) -> bool:
			return (
				not option.required_mastery_nodes.is_empty()
				and option.is_unlocked_by_mastery(chosen_node_ids)
			)
	)
