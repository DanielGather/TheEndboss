class_name GameConfig
extends Resource
## Globale Zeitwerte (gameConfig in game.config.ts). Es gibt keinen Tick und keinen Autosave-Timer
## mehr, deshalb bleibt nur der Deckel für Frames in den Echtzeit-Läufen (Dungeon, Boss).

@export_group("Echtzeit-Läufe")
## Größtes Delta in Millisekunden, das ein einzelnes Frame in Dungeon und Boss-Kampf gutschreibt.
## Ein Ruckler oder ein gezogenes Fenster darf nicht als Sprung zählen. Größere Lücken werden
## verworfen, nicht nachgeholt. Referenzwert (maxTickDeltaMs): 1000.
@export var max_frame_delta_ms: int = 1000


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_frame_delta_ms <= 0:
		problems.append("max_frame_delta_ms muss größer als 0 sein (ist %d)." % max_frame_delta_ms)
	return problems
