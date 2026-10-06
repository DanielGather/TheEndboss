class_name LevelUpChoices
extends RefCounted
## Welche Upgrade-Optionen bei einem Level-up zur Auswahl stehen (`selectLevelUpChoices.ts` in
## TheIdle, PRD_Dungeon_Survival_Modus Abschnitt 5.3): reine Funktionen ohne Szene (Regel 5: die
## Entscheidung getrennt vom Anwenden und vom Pausieren). Der Zufall kommt als
## `RandomNumberGenerator` herein.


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


## Wählt bis zu `count` zufällige, nicht wiederholte Einträge (PRD 5.3: "künftig eine zufällige
## Teilmenge, sobald mehr als `upgradeChoicesPerLevelUp` Einträge existieren"): Fisher-Yates über
## eine Kopie, danach die ersten `count`. Die Referenz würfelt mit `floor(random() * (i + 1))`;
## `randf()` kann 1,0 liefern und der Index läge dann außerhalb, deshalb `randi_range(0, i)`. Ein
## Aufruf verbraucht immer `Anzahl - 1` Würfe, auch bei kleinem `count`.
static func pick_random_subset(
	options: Array[AbilityUpgradeOption], count: int, rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	var shuffled_options: Array[AbilityUpgradeOption] = options.duplicate()
	for index in range(shuffled_options.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var swapped_option := shuffled_options[index]
		shuffled_options[index] = shuffled_options[swap_index]
		shuffled_options[swap_index] = swapped_option

	var picked_options: Array[AbilityUpgradeOption] = []
	picked_options.assign(shuffled_options.slice(0, maxi(count, 0)))
	return picked_options


## Die Auswahl bei einem Level-up: Optionen der aktiven Fähigkeit (oder für jede, `ANY`), ohne die,
## die ihr Limit je Lauf (`max_picks_per_run`, Daniel-Feature) erreicht haben, und ohne die, deren
## Voraussetzung (`requires_upgrade_id`) noch nie gewählt wurde. `pick_counts` (Option-ID → wie oft
## gewählt) zählt der Aufrufer, damit diese Funktion rein bleibt. Kann eine leere Liste liefern,
## wenn nichts mehr verfügbar ist: Der Aufrufer muss diesen Fall behandeln.
static func select(
	ability_id: DungeonAbility.Id,
	all_options: Array[AbilityUpgradeOption],
	pick_counts: Dictionary[String, int],
	choices_per_level_up: int,
	rng: RandomNumberGenerator
) -> Array[AbilityUpgradeOption]:
	var eligible_options: Array[AbilityUpgradeOption] = []
	for option in all_options:
		if _is_eligible(option, ability_id, pick_counts):
			eligible_options.append(option)
	return pick_random_subset(eligible_options, choices_per_level_up, rng)


static func _is_disabled(
	option: AbilityUpgradeOption, disabled_ability_ids: Array[DungeonAbility.Id]
) -> bool:
	for disabled_ability_id in disabled_ability_ids:
		if option.is_scoped_to(disabled_ability_id) or option.effect.unlocks(disabled_ability_id):
			return true
	return false


static func _is_eligible(
	option: AbilityUpgradeOption,
	ability_id: DungeonAbility.Id,
	pick_counts: Dictionary[String, int]
) -> bool:
	if not option.applies_to(ability_id):
		return false
	if option.has_requirement() and pick_counts.get(option.requires_upgrade_id, 0) == 0:
		return false
	if not option.has_pick_limit():
		return true
	return pick_counts.get(option.id, 0) < option.max_picks_per_run
