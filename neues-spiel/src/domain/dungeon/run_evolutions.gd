class_name RunEvolutions
extends RefCounted
## Zauberrang und Entwicklung des Start-Zaubers in einem Lauf (PRD Karten, Builds und
## Entwicklungen 9.2, 9.3): wie viele Zauberkarten gewählt wurden, welche Entwicklung und ob über
## sie und ihre Vollendung schon entschieden ist.
## Beides ist endgültig: Abgelehnt kommt das Angebot im Lauf nicht wieder. Gehört zum
## `RunUpgradeState`; Zustand eines Laufs, nie im Spielstand.

## Ränge des Dev-Schalters „Zauberrang +1“ (nur im Debug-Build, Etappe A7), zusätzlich zu den
## Wahlen.
var extra_spell_rank: int = 0

var _spell_card_picks: int = 0
var _chosen_evolution_id: String = ""
var _is_evolution_declined: bool = false
var _is_completion_decided: bool = false


## Merkt eine Wahl: Zauberkarten und Stufen von Meisterkarten (Kartenpool `SPELL`) heben den Rang,
## Entwicklung und Vollendung werden entschieden. Eine Verschmelzung des Start-Zaubers entscheidet
## die Stufe der Vollendung (entweder-oder, PRD 9.3).
func record_choice(option: AbilityUpgradeOption) -> void:
	if option.card_pool == AbilityUpgradeOption.CardPool.SPELL:
		_spell_card_picks += 1
	if not option.is_evolution():
		return
	if option.is_completion() or option.is_spell_fusion():
		_is_completion_decided = true
		return
	_chosen_evolution_id = option.id


## Der Zauberrang des Start-Zaubers (PRD 9.2): jede Wahl einer Zauberkarte und jede Stufe einer
## Meisterkarte (beide nur für den Start-Zauber ziehbar), dazu die Ränge des Dev-Schalters.
func get_spell_rank() -> int:
	return _spell_card_picks + extra_spell_rank


## Lehnt das offene Angebot ab: das von Rang 10 (`is_completion_stage`: Vollendung und
## Verschmelzungen, Daniel 08.12.2026: beide sind dann weg), sonst die Entwicklung.
func decline_open_offer(is_completion_stage: bool) -> void:
	if not is_completion_stage:
		_is_evolution_declined = true
		return
	_is_completion_decided = true


## Die ID der gewählten Entwicklung, leer ohne.
func get_chosen() -> String:
	return _chosen_evolution_id


## Ist über die Entwicklung schon entschieden (gewählt oder abgelehnt)?
func is_evolution_decided() -> bool:
	return not _chosen_evolution_id.is_empty() or _is_evolution_declined


## Ist über die Vollendung schon entschieden (gewählt oder abgelehnt)?
func is_completion_decided() -> bool:
	return _is_completion_decided
