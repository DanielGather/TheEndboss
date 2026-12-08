class_name StartUpgrades
extends RefCounted
## Die Upgrades, mit denen ein Lauf beginnt (Vorbestimmung, PRD_Relikte_Katalog 4.2): je ID die
## Option des Pools, in der Reihenfolge der Relikte. Freischaltungen zählen auf
## `max_active_abilities`; was nicht mehr passt, fällt weg (und wird vor dem Lauf gewarnt). Eine
## Form fällt in einem Frost-Lauf weg (PRD Karten 11, bis Phase B). Rein.


## Die Optionen, die zu Laufbeginn wie gewählte Karten auf Stufe 1 gehen.
static func pick(
	upgrade_ids: Array[String],
	state: RunUpgradeState,
	abilities: DungeonAbilitiesConfig,
	pool: UpgradePoolConfig
) -> Array[AbilityUpgradeOption]:
	var picked: Array[AbilityUpgradeOption] = []
	var active_count := state.get_active_ability_count()
	for upgrade_id in upgrade_ids:
		var option := abilities.get_upgrade(upgrade_id)
		if option == null or state.get_stacks(upgrade_id) > 0:
			continue
		var granted := option.get_effect_for_stack(1).get_granted_ability_id()
		if RunBuild.FORM_ABILITIES.has(granted) and not state.build.offers_forms():
			continue
		var unlocks := (
			granted != AbilityUpgradeEffect.NO_ABILITY
			and not state.is_ability_active(granted as DungeonAbility.Id)
		)
		if unlocks and active_count >= pool.max_active_abilities:
			continue
		if unlocks:
			active_count += 1
		picked.append(option)
	return picked


## Wie viele der Start-Upgrades wegfallen, weil keine Fähigkeitsplätze frei sind (für die Warnung
## vor dem Lauf).
static func count_dropped(upgrade_ids: Array[String], content: DungeonContent) -> int:
	var state := RunUpgradeState.new()
	state.configure(content.abilities.upgrades, content.abilities.get_ability_tags())
	return (
		upgrade_ids.size()
		- pick(upgrade_ids, state, content.abilities, content.upgrade_pool).size()
	)
