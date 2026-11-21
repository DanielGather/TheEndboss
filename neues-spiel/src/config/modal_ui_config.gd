class_name ModalUiConfig
extends Resource
## Symbol und Tooltip des Schließen-Knopfs der Fenster (`UiModal`, PRD UI-Überarbeitung, Etappe 6;
## neu, ohne Vorbild in TheIdle).

@export_group("Schließen")
## Symbol des Knopfs oben rechts (Lucide, weiß; das Theme färbt es ein).
@export var close_icon: Texture2D = null
## Tooltip des Knopfs.
@export var close_tooltip: String = "Schließen"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if close_icon == null:
		problems.append("close_icon fehlt.")
	if close_tooltip.strip_edges().is_empty():
		problems.append("close_tooltip fehlt.")
	return problems
