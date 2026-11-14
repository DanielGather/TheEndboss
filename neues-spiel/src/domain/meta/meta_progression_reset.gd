class_name MetaProgressionReset
extends RefCounted
## Was die Reset-Knöpfe im Profil mit dem Meilenstein-Fortschritt machen (PRD Account-Meilensteine
## 5): Die Config entscheidet, ob er bleibt oder leer wird. Die einzige Stelle mit dieser Regel;
## die Reset-Aktionen rufen nur diese beiden Funktionen.


## „Neustart (Statistiken behalten)“.
static func on_soft_reset(
	state: MetaProgressionState, config: MetaProgressionResetConfig
) -> MetaProgressionState:
	return state if config.milestones_survive_soft_reset else MetaProgressionState.create_empty()


## „Fortschritt zurücksetzen“.
static func on_hard_reset(
	state: MetaProgressionState, config: MetaProgressionResetConfig
) -> MetaProgressionState:
	return state if config.milestones_survive_hard_reset else MetaProgressionState.create_empty()
