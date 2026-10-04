class_name DisplayConfig
extends Resource
## Einstellungen der Darstellung, die nicht in `project.godot` stehen: wie groß das Fenster ist,
## wenn man mit F11 oder Alt+Enter aus dem Vollbild zurückschaltet. Das Spiel startet im Vollbild
## (`display/window/size/mode` in `project.godot`).

@export_group("Fenster")
## Welcher Bruchteil des nutzbaren Bildschirms (ohne Taskleiste) das Fenster nach dem Zurückschalten
## in beide Richtungen einnimmt. Größer als 0, höchstens 1. Das Fenster liegt in der Mitte des
## Bildschirms, auf dem das Spiel gerade läuft.
@export var windowed_screen_fraction: float = 0.8


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if (
		is_nan(windowed_screen_fraction)
		or windowed_screen_fraction <= 0.0
		or windowed_screen_fraction > 1.0
	):
		problems.append(
			"windowed_screen_fraction muss in (0, 1] liegen (ist %s)." % windowed_screen_fraction
		)
	return problems
