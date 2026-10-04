class_name LabeledProgressBar
extends VBoxContainer
## Ein Fortschrittsbalken mit optionaler Beschriftung darüber (ProgressBar.tsx in TheIdle). Der
## Anteil läuft von 0 bis 1 und wird begrenzt. Die Füllfarbe (Prop `color` der Referenz) ist eine
## Theme-Variante des Balkens (`bar_theme_variation`, z. B. "XpProgressBar"), keine Zahl im Code.

## Theme-Variante des Balkens (leer = der Standardbalken des Themes).
@export var bar_theme_variation: StringName = &""

@onready var _caption_label: Label = %CaptionLabel
@onready var _bar: ProgressBar = %Bar


func _ready() -> void:
	_bar.theme_type_variation = bar_theme_variation


## Zeigt den Anteil (0 bis 1, außerhalb wird begrenzt) und darüber eine Beschriftung; ohne
## Beschriftung entfällt die Zeile.
func show_progress(fraction: float, caption: String = "") -> void:
	_bar.value = clampf(fraction, 0.0, 1.0) * _bar.max_value
	_caption_label.text = caption
	_caption_label.visible = not caption.is_empty()
