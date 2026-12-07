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


## Legt einen farbigen Rand um den Balken (z. B. bläulich unter Geisterbrand); `clear_border`
## nimmt ihn weg.
func show_border(color: Color, width_px: int) -> void:
	var background := _bar.get_theme_stylebox(&"background")
	if not background is StyleBoxFlat:
		return
	var bordered := (background as StyleBoxFlat).duplicate() as StyleBoxFlat
	bordered.border_color = color
	bordered.set_border_width_all(width_px)
	_bar.add_theme_stylebox_override(&"background", bordered)


## Färbt die Füllung (eine Kopie der Theme-Füllung) und schrägt sie um `skew` (StyleBox-Skew,
## waagerecht; dann mit eckigen Ecken, damit die Schräge zu sehen ist), z. B. für die Barriere im
## HUD.
func show_fill(color: Color, skew: float) -> void:
	var fill := _bar.get_theme_stylebox(&"fill")
	if not fill is StyleBoxFlat:
		return
	var styled := (fill as StyleBoxFlat).duplicate() as StyleBoxFlat
	styled.bg_color = color
	styled.skew = Vector2(skew, 0.0)
	if skew != 0.0:
		styled.set_corner_radius_all(0)
	_bar.add_theme_stylebox_override(&"fill", styled)


## Ein Material für den Balken selbst (z. B. bewegtes Licht), ohne die Beschriftung.
func set_bar_material(bar_material: Material) -> void:
	_bar.material = bar_material


## Der Balken selbst (ohne Beschriftung), z. B. als Halter für eine Überlagerung
## (`SelfBurnBarOverlay`).
func get_bar_control() -> Control:
	return _bar


func clear_border() -> void:
	_bar.remove_theme_stylebox_override(&"background")


## Zeigt den Anteil (0 bis 1, außerhalb wird begrenzt) und darüber eine Beschriftung; ohne
## Beschriftung entfällt die Zeile.
func show_progress(fraction: float, caption: String = "") -> void:
	_bar.value = clampf(fraction, 0.0, 1.0) * _bar.max_value
	_caption_label.text = caption
	_caption_label.visible = not caption.is_empty()
