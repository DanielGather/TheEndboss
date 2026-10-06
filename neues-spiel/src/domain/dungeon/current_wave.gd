class_name CurrentWave
extends RefCounted
## Welche Welle für die Anzeige gerade "aktuell" ist (`getCurrentWaveNumber` in currentWave.ts in
## TheIdle, Daniel-Feature "Welle 1, Welle 2 etc."): eine reine Funktion (Regel 5).


## 1-basierte Nummer der zuletzt gestarteten Welle, unabhängig von ihrem Ende: Wellen dürfen sich
## laut PRD 6.2 überlappen, der Spieler gilt ab dem Start einer Welle als "in ihr", selbst wenn
## eine frühere noch nachspawnt. 0, falls noch keine Welle begonnen hat (in der echten Config nicht
## erreichbar, da Welle 1 bei 0 beginnt, aber wichtig für leere oder künftige Configs).
static func get_number(waves: Array[DungeonWaveDef], elapsed_seconds: float) -> int:
	var current_index := -1
	for wave_index in waves.size():
		if waves[wave_index].start_at_sec <= elapsed_seconds:
			current_index = wave_index
	return current_index + 1
