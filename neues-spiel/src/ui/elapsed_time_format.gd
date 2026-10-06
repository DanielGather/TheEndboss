class_name ElapsedTimeFormat
extends RefCounted
## Eine Laufzeit als "m:ss" (`formatElapsed` in DungeonHud.tsx und `formatDuration` in
## DungeonResultScreen.tsx in TheIdle, beide gleich): angefangene Sekunden zählen nicht
## (`Math.floor`), die Minuten wachsen über 59 hinaus ("61:01").


static func format_elapsed(seconds: float) -> String:
	var total_seconds := maxi(floori(seconds), 0)
	var minutes := floori(total_seconds / 60.0)
	return "%d:%02d" % [minutes, total_seconds % 60]
