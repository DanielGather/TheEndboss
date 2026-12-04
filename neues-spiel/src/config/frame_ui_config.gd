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

@export_group("Im Inventar")
## Wie deckend der Rand um ein Bonusfeld ist (0 bis 1). Der Rand bleibt sichtbar, wenn ein Item auf
## dem Bonusfeld liegt.
@export var bonus_cell_border_alpha: float = 0.55
## Breite des Rands um ein Bonusfeld im Inventar, in Pixeln. 0 = kein Rand.
@export var bonus_cell_border_px: int = 1
## Im Lager wirken Rahmen nicht: Ihre Farben werden mit diesem Faktor durchsichtiger (0 bis 1).
@export var storage_dim_factor: float = 0.45
## Schriftgröße der Füllstand-Anzeige am Rahmen ("6 / 9"), in Pixeln.
@export var fill_label_font_size_px: int = 14
## Farbe der Füllstand-Anzeige, solange der Rahmen nicht voll ist.
@export var fill_label_color: Color = Color.WHITE

@export_group("Umrandung (aktives Raster)")
## Rahmen liegen als Umrandung (PRD_Rahmen_Umrandung 4, Wunsch von Daniel vom 22.11.2026): Farbe der
## dünnen Linie in der Formvorschau, solange der Typ noch nicht gewürfelt ist (Gold). Ein Rahmen im
## Raster hat die Farbe seines Typs (`FrameTypeDef.accent_color`), auch sein Griff.
@export var outline_color: Color = Color("e5b84c")
## Breite dieser Linie in Pixeln.
@export var outline_width_px: float = 2.0
## Breite der Linie, solange die Maus auf dem Griff steht, in Pixeln.
@export var outline_hover_width_px: float = 3.0
## Breite des Leuchtens um die Linie eines vollen Rahmens, in Pixeln (pulsiert wie
## `complete_glow_color`).
@export var outline_glow_width_px: float = 6.0
## Kantenlänge des Griffs an der oberen linken Ecke der Fläche, in Pixeln; seine Mitte liegt auf der
## Ecke. Nur er nimmt die Maus an (Ziehen, Umschalt + Klick, Infokasten).
@export var handle_size_px: int = 20
## Symbol auf dem Griff (Lucide, weiß; die Farbe des Typs färbt es).
@export var handle_icon: Texture2D = preload("res://assets/icons/lucide/move.svg")
## Hintergrund des Griffs.
@export var handle_background_color: Color = Color("1d1a12")
## Farbe des Symbols, solange die Maus auf dem Griff steht.
@export var handle_hover_icon_color: Color = Color("1d1a12")

@export_group("Leuchten (Rahmen voll)")
## Geringste Deckkraft der Leuchtfarbe beim Pulsieren (0 bis 1).
@export var glow_min_alpha: float = 0.10
## Höchste Deckkraft der Leuchtfarbe beim Pulsieren (0 bis 1).
@export var glow_max_alpha: float = 0.40
## Dauer eines ganzen Pulses (hell, dunkel, hell) in Sekunden.
@export var glow_pulse_duration_s: float = 1.6
## Ein voller Rahmen leuchtet auf der ganzen Fläche: Faktor auf die pulsierende Deckkraft (1 = wie
## das Leuchten der Linie, mehr = kräftiger; höchstens 1 Deckkraft).
@export_range(0.0, 3.0, 0.05) var complete_area_glow_factor: float = 1.5

@export_group("Leuchten (Raster voll umrahmt)")
## Farbe des Rands des aktiven Rasters, wenn jedes Feld in einer Fläche liegt (Gold).
@export var full_grid_border_color: Color = Color("ffc23d")
## Faktor auf die pulsierende Deckkraft des Scheins um das Raster (höchstens 1 Deckkraft).
@export_range(0.0, 3.0, 0.05) var full_grid_glow_factor: float = 1.5
## Breite des pulsierenden Scheins außen um den goldenen Rand in Pixeln (0 = keiner).
@export var full_grid_glow_width_px: float = 12.0

@export_group("Vorschau beim Ziehen")
## Farbe der Bonusfelder, auf denen das gezogene Item komplett läge (grün).
@export var item_fits_color: Color = Color(0.3, 0.85, 0.4, 0.45)

@export_group("Texte")
## Füllstand am Rahmen; `%d` belegte, dann `%d` alle Bonusfelder.
@export var fill_format: String = "%d / %d"
## Füllstand am vollen Rahmen; `%d` belegte, dann `%d` alle Bonusfelder.
@export var complete_fill_format: String = "%d / %d ✓"
## Zeile im Infokasten des Rahmens; `%d` ist die Zahl der Bonusfelder.
@export var tooltip_bonus_cells_format: String = "Bonusfelder: %d"
## Zeile im Infokasten des Rahmens: sein Typ (PRD_Rahmen_Umrandung 3.2); `{type}` Name des Typs.
@export var tooltip_type_format: String = "Typ: {type}"
## Zeile im Infokasten des Rahmens; `{stats}` die Werte des Typs, `{percent}` sein Bonus.
@export var tooltip_type_bonus_format: String = "{stats} +{percent} % für Items in der Fläche"
## Wie `tooltip_type_bonus_format` für Typen mit festem Bonus je Feld (Weite, Nachwirkung);
## `{percent}` der Bonus je belegtem Feld.
@export var tooltip_type_flat_format: String = "{stats} +{percent} % je belegtes Feld der Fläche"
## Wie `tooltip_type_flat_format` für Typen, deren Wert eine Zahl ist (Schutz: Barriere);
## `{amount}` der Bonus je belegtem Feld.
@export var tooltip_type_number_format: String = "{stats} +{amount} je belegtes Feld der Fläche"
## Zeile im Infokasten des Rahmens; `{percent}` der Bonus einer vollen Fläche.
@export var tooltip_complete_bonus_format: String = "Volle Fläche: weitere +{percent} %"
## Wie `tooltip_complete_bonus_format` für Typen mit festem Bonus je Feld: Die volle Fläche
## vervielfacht deren Bonus; `{percent}` um wie viel Prozent.
@export var tooltip_complete_flat_format: String = "Volle Fläche: Bonus um {percent} % höher"
## Zeile im Infokasten des Rahmens im aktiven Raster; `%d` belegte, dann `%d` alle Bonusfelder.
@export var tooltip_fill_format: String = "%d / %d belegt"
## Zeile im Infokasten des Rahmens im Lager.
@export var tooltip_storage_hint: String = "Wirkt nur im aktiven Inventar"
## Zeile im Infokasten eines Items im Rahmen; `{frame}` Name des Rahmens, `{type}` sein Typ,
## `{stats}` die Werte des Typs, `{percent}` der Bonus darauf.
@export var tooltip_in_frame_format: String = "{frame} ({type}): {stats} +{percent} %"
## Wie `tooltip_in_frame_format`, wenn die Fläche voll ist.
@export
var tooltip_in_frame_complete_format: String = "{frame} ({type}): {stats} +{percent} % (voll)"
## Wie `tooltip_in_frame_format` für Typen, deren Wert eine Zahl ist (Schutz: Barriere); `{amount}`
## was der ganze Rahmen gerade gibt.
@export var tooltip_in_frame_number_format: String = "{frame} ({type}): {stats} +{amount}"
## Wie `tooltip_in_frame_number_format`, wenn die Fläche voll ist.
@export
var tooltip_in_frame_number_complete_format: String = "{frame} ({type}): {stats} +{amount} (voll)"
## Zeile im Infokasten jedes Items, wenn das ganze aktive Raster umrahmt ist; `{percent}` der
## Bonus auf alle Werte.
@export var tooltip_full_grid_format: String = "Raster voll umrahmt: +{percent} % auf alle Werte"
## Trennt die Namen zweier Werte eines Typs ("Krit-Chance und Krit-Schaden").
@export var stats_joiner: String = " und "

@export_group("Vorschau")
## Kantenlänge eines Felds in der Formvorschau, in Pixeln.
@export var preview_cell_size_px: int = 18
## Farbe der leeren Felder im Raster hinter der Form (`FramePatternPreview.show_grid`).
@export var preview_grid_color: Color = Color(1.0, 1.0, 1.0, 0.12)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if preview_cell_size_px <= 0:
		problems.append(
			"preview_cell_size_px muss größer als 0 sein (ist %d)." % preview_cell_size_px
		)
	if frame_color.a <= 0.0:
		problems.append("frame_color ist durchsichtig: Der Rahmen wäre nicht zu sehen.")
	if bonus_cell_color.a <= 0.0:
		problems.append("bonus_cell_color ist durchsichtig: Die Bonusfelder wären nicht zu sehen.")
	if outline_color.a <= 0.0:
		problems.append("outline_color ist durchsichtig: Die Umrandung wäre nicht zu sehen.")
	problems.append_array(ConfigChecks.find_positive_problems("outline_width_px", outline_width_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("outline_hover_width_px", outline_hover_width_px)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("outline_glow_width_px", outline_glow_width_px)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("full_grid_glow_width_px", full_grid_glow_width_px)
	)
	if handle_size_px <= 0:
		problems.append("handle_size_px muss größer als 0 sein (ist %d)." % handle_size_px)
	if handle_icon == null:
		problems.append("handle_icon fehlt.")
	_append_inventory_problems(problems)
	_append_text_problems(problems)
	return problems


func _append_inventory_problems(problems: Array[String]) -> void:
	var fractions: Dictionary[String, float] = {
		"bonus_cell_border_alpha": bonus_cell_border_alpha,
		"storage_dim_factor": storage_dim_factor,
		"glow_min_alpha": glow_min_alpha,
		"glow_max_alpha": glow_max_alpha,
	}
	for fraction_name in fractions:
		problems.append_array(
			ConfigChecks.find_range_problems(fraction_name, fractions[fraction_name], 0.0, 1.0)
		)
	if glow_min_alpha > glow_max_alpha:
		problems.append("glow_min_alpha darf nicht größer sein als glow_max_alpha.")
	problems.append_array(
		ConfigChecks.find_positive_problems("glow_pulse_duration_s", glow_pulse_duration_s)
	)
	if bonus_cell_border_px < 0:
		problems.append(
			"bonus_cell_border_px darf nicht negativ sein (ist %d)." % bonus_cell_border_px
		)
	if fill_label_font_size_px <= 0:
		problems.append(
			"fill_label_font_size_px muss größer als 0 sein (ist %d)." % fill_label_font_size_px
		)


func _append_text_problems(problems: Array[String]) -> void:
	var texts: Dictionary[String, String] = {
		"fill_format": fill_format,
		"complete_fill_format": complete_fill_format,
		"tooltip_bonus_cells_format": tooltip_bonus_cells_format,
		"tooltip_type_format": tooltip_type_format,
		"tooltip_type_bonus_format": tooltip_type_bonus_format,
		"tooltip_type_flat_format": tooltip_type_flat_format,
		"tooltip_type_number_format": tooltip_type_number_format,
		"tooltip_complete_bonus_format": tooltip_complete_bonus_format,
		"tooltip_complete_flat_format": tooltip_complete_flat_format,
		"tooltip_fill_format": tooltip_fill_format,
		"tooltip_storage_hint": tooltip_storage_hint,
		"tooltip_in_frame_format": tooltip_in_frame_format,
		"tooltip_in_frame_complete_format": tooltip_in_frame_complete_format,
		"tooltip_in_frame_number_format": tooltip_in_frame_number_format,
		"tooltip_in_frame_number_complete_format": tooltip_in_frame_number_complete_format,
		"tooltip_full_grid_format": tooltip_full_grid_format,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
