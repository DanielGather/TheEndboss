class_name RunWaypoints
extends RefCounted
## Die Wegmarken eines Laufs (PRD Karten, Builds und Entwicklungen 10): welche schon angeboten
## wurden und welche Optionen gewählt sind. Die gewählten zählen nicht als Karten (nicht in
## `RunUpgradeState.get_chosen_ids`, nicht für Resonanz, Opfer oder Meilensteine der Karten); ihre
## Effekte gehen aber wie Karten in die Summe. Zustand eines Laufs, nie im Spielstand.

## Faktor auf die Resonanz der Tags des gewählten Pfads (`WaypointConfig.path_resonance_factor`).
var path_resonance_factor: float = 1.0

## Die Zauber aus Zauberbund (PRD 10.3), die neben dem Start-Zauber zaubern; leer = keiner.
var bond_ability_ids: Array[DungeonAbility.Id] = []

var _picks: Array[WaypointOption] = []
var _offered_levels: Dictionary[int, bool] = {}


## Merkt sich, dass die Wegmarke dieses Levels angeboten wurde (sie kommt kein zweites Mal).
func mark_offered(level: int) -> void:
	_offered_levels[level] = true


func is_offered(level: int) -> bool:
	return _offered_levels.has(level)


## Merkt sich eine gewählte Option (sie zählt nicht als Karte, ihr Effekt wirkt wie einer); ihre
## Tags bekommt die Fähigkeit ihrer Geltung im `build`.
func choose(option: WaypointOption, build: RunBuild) -> void:
	_picks.append(option)
	if option.adds_tags != 0:
		build.add_tags(option.get_target_ability(build.get_start_ability_id()), option.adds_tags)


## Zauberbund: Der Zauber zaubert ab jetzt neben dem Start-Zauber (`DungeonSpellBond`); sein
## Element zählt im `build` für die Reaktionen.
func bond(ability_id: DungeonAbility.Id, build: RunBuild) -> void:
	if bond_ability_ids.has(ability_id):
		return
	bond_ability_ids.append(ability_id)
	build.add_bond_spell(ability_id)


## Die gewählten Optionen in der Reihenfolge der Wahl (eine Kopie).
func get_picks() -> Array[WaypointOption]:
	return _picks.duplicate()


func has_picked(option_id: String) -> bool:
	return _picks.any(func(pick: WaypointOption) -> bool: return pick.id == option_id)


## Die Tags aller gewählten Pfade (`AbilityTag`-Bitfeld); 0 = kein Pfad.
func get_path_tags() -> int:
	var tags := 0
	for pick in _picks:
		tags |= pick.path_tags
	return tags


## Die Effekte aller gewählten Optionen (für die Werte des Charakters, wie
## `RunUpgradeState.get_chosen_effects`).
func get_effects() -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for pick in _picks:
		effects.append(pick.effect)
	return effects


## Die Effekte der gewählten Optionen, die für diese Fähigkeit mit diesen Tags gelten (nach der
## Geltung der Option und der Tag-Regel des Effekts, wie die Karten in
## `AbilityStats.select_applicable_upgrade_effects`).
func get_effects_for(
	ability_id: DungeonAbility.Id, ability_tags: int
) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for pick in _picks:
		# Ein Pfad wirkt nur auf Fähigkeiten mit seinen Tags (Sturmschütze nur auf Geschosse).
		var fits_path := pick.path_tags == 0 or AbilityTag.matches_any(ability_tags, pick.path_tags)
		if fits_path and pick.applies_to(ability_id) and pick.effect.applies_to_tags(ability_tags):
			effects.append(pick.effect)
	return effects


## Wie oft jede Option in diesem Lauf gewählt wurde (für die Meilensteine).
func get_pick_counts() -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	for pick in _picks:
		counts[pick.id] = counts.get(pick.id, 0) + 1
	return counts
