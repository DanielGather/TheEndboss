class_name FrameUiConfig
extends Resource
## Farben und Maße der Rahmen-Darstellung (PRD Juwelier 9): die Formvorschau in der Rezeptkarte des
## Juwelier (`FramePatternPreview`) und später die Rahmen im Inventar. Die Boni selbst stehen in
## `FrameDef`, die Texte in der `JewelcraftingUiConfig`.

@export_group("Farben")
## Farbe der Rahmenfelder (Kupfer).
@export var frame_color: Color = Color("b87333")
## Leichte Tönung der Bonusfelder; durchsichtig, damit man Items darauf noch sieht.
@export var bonus_cell_color: Color = Color(0.72, 0.45, 0.2, 0.18)
## Leuchtfarbe, wenn ein Rahmen voll ist.
@export var complete_glow_color: Color = Color("ffc23d")

@export_group("Vorschau")
## Kantenlänge eines Felds in der Formvorschau, in Pixeln.
@export var preview_cell_size_px: int = 18
## Breite der Linie um ein Bonusfeld in der Formvorschau, in Pixeln. 0 = keine Linie.
@export var preview_bonus_border_px: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if preview_cell_size_px <= 0:
		problems.append(
			"preview_cell_size_px muss größer als 0 sein (ist %d)." % preview_cell_size_px
		)
	if preview_bonus_border_px < 0:
		problems.append(
			"preview_bonus_border_px darf nicht negativ sein (ist %d)." % preview_bonus_border_px
		)
	if frame_color.a <= 0.0:
		problems.append("frame_color ist durchsichtig: Der Rahmen wäre nicht zu sehen.")
	if bonus_cell_color.a <= 0.0:
		problems.append("bonus_cell_color ist durchsichtig: Die Bonusfelder wären nicht zu sehen.")
	return problems
