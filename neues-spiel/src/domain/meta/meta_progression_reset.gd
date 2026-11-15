class_name MetaProgressionReset
extends RefCounted
## Was die Reset-Knöpfe im Profil mit Charakter-Level und Passivbaum machen (früher die
## Meilensteine): Die Config entscheidet, ob sie bleiben oder leer werden. Die einzige Stelle mit
## dieser Regel; die Reset-Aktionen rufen nur diese beiden Funktionen.


## „Neustart (Statistiken behalten)“.
static func on_soft_reset(
	state: MetaProgressionState, config: MetaProgressionResetConfig
) -> MetaProgressionState:
	return state if config.level_survives_soft_reset else MetaProgressionState.create_empty()


## „Fortschritt zurücksetzen“.
static func on_hard_reset(
	state: MetaProgressionState, config: MetaProgressionResetConfig
) -> MetaProgressionState:
	return state if config.level_survives_hard_reset else MetaProgressionState.create_empty()
