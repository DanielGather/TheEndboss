class_name AbilityMasteryProgress
extends RefCounted
## Der Fortschritt einer Fähigkeit in ihrem Talentbaum über den ganzen Account (PRD
## Feuerball-Talentbaum 4.3): ihre kumulativen Kills und die gewählte Option je Rang. Wie die
## anderen Wertobjekte wird er nach `create` nie verändert; jede Änderung gibt einen neuen zurück.
## Die Kills sinken nie, auch nicht beim Umskillen oder Zurücksetzen.

## Index einer Option, die (noch) nicht gewählt ist.
const NOT_CHOSEN: int = -1

## Die Fähigkeit (`AbilityHit.source_ability_id`), z. B. &"fireball".
var ability_id: StringName
## Kumulative Kills dieser Fähigkeit. Nie negativ.
var total_kills: int
## Gewählte Option je Rang (0-basiert); `NOT_CHOSEN` = noch nicht gewählt. Kürzer als die Zahl der
## Ränge, wenn spätere Ränge noch nie gewählt wurden.
var chosen_option_indices: Array[int]


static func create(
	progress_ability_id: StringName, kills: int, chosen: Array[int] = []
) -> AbilityMasteryProgress:
	assert(not progress_ability_id.is_empty(), "Der Fortschritt braucht eine Fähigkeit.")
	assert(kills >= 0, "Die Kills sind nie negativ: %d" % kills)
	var progress := AbilityMasteryProgress.new()
	progress.ability_id = progress_ability_id
	progress.total_kills = kills
	progress.chosen_option_indices = chosen.duplicate()
	return progress


## Eine Fähigkeit ohne Kills und ohne Wahl.
static func create_empty(progress_ability_id: StringName) -> AbilityMasteryProgress:
	return create(progress_ability_id, 0)


## Die gewählte Option dieses Rangs, oder `NOT_CHOSEN`.
func get_chosen_option_index(rank_index: int) -> int:
	if rank_index < 0 or rank_index >= chosen_option_indices.size():
		return NOT_CHOSEN
	return chosen_option_indices[rank_index]


## Mit `kills` weiteren Kills; die Wahl bleibt.
func with_added_kills(kills: int) -> AbilityMasteryProgress:
	return create(ability_id, total_kills + kills, chosen_option_indices)


## Mit dieser Option auf diesem Rang (Wählen und kostenloses Umskillen); die Kills bleiben. Ob die
## Wahl erlaubt ist, prüft `MasteryCalc.check_choice` vorher.
func with_choice(rank_index: int, option_index: int) -> AbilityMasteryProgress:
	var chosen := chosen_option_indices.duplicate()
	while chosen.size() <= rank_index:
		chosen.append(NOT_CHOSEN)
	chosen[rank_index] = option_index
	return create(ability_id, total_kills, chosen)
