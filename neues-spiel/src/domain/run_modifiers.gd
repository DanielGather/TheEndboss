class_name RunModifiers
extends RefCounted
## Was Verbrauchsgüter (und später Relikte) an einem Dungeon-Lauf ändern (PRD_Verbrauchsgueter_
## Verbannen 4.1): vor Laufbeginn aus allen Quellen gebaut (`RunModifiersBuilder`) und dem Lauf
## übergeben; Level-up und Lauf lesen nur diese eine Struktur. Neue Felder haben immer einen
## neutralen Standardwert (0, 1.0, `false`).

## Rerolls zusätzlich zu `UpgradePoolConfig.rerolls_per_run`.
var extra_rerolls: int = 0
## Verbannungen zusätzlich zu `UpgradePoolConfig.base_banishes_per_run`.
var extra_banishes: int = 0
## Level-ups direkt zu Laufbeginn.
var start_level_ups: int = 0


## Ohne Quellen: alles neutral.
static func create_neutral() -> RunModifiers:
	return RunModifiers.new()
