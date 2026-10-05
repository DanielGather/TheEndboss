class_name PracticeReadout
extends CanvasLayer
## Die Anzeige des Übungsziels in der Arena, die Debug-Hilfe der Phase 7b: ein Feld oben links mit
## den Textzeilen aus `PracticeReport`. Sie ist ein Baustein: Sie kennt weder `GameState` noch die
## Arena, sie zeigt, was ihr `show_report` übergibt. Eine eigene Ebene, die die Kamera der Arena
## nicht mitzoomt; Aussehen im Theme (`HintPanel`, `DimLabel`), sie fängt keine Mausklicks ab.

var _text: String = ""

@onready var _report: Label = %Report


## Zeigt diese Zeilen untereinander. Wer vor dem Einhängen aufruft, dessen Text kommt mit
## `_ready()`.
func show_report(lines: Array[String]) -> void:
	_text = "\n".join(lines)
	if is_node_ready():
		_report.text = _text


func _ready() -> void:
	_report.text = _text
