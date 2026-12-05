class_name RecipePickerUiConfig
extends Resource
## Maße und Texte der Rezeptübersicht, die Schmiede und Juwelier teilen (`RecipePicker`,
## `RecipeInfo`): ein großes Fenster mit einer Karte je Rezept. Jede Karte zeigt die Form des
## Stücks (so viele Felder belegt es im Raster), Name, Kosten, Größe und Werte. Die Rezepte selbst
## (Barren, Level, XP) stehen in den Rezept-Configs; hier stehen nur Darstellung und Vorlagen.

@export_group("Fenster")
## Titel der Rezeptübersicht.
@export var picker_title: String = "Rezept wählen"
## Beschriftung des Knopfs, der die Übersicht ohne Wahl schließt.
@export var close_button_text: String = "✕"
## Anteil des Bildschirms (Breite, Höhe, je 0 bis 1), den die Übersicht einnimmt.
@export var popup_screen_ratio: Vector2 = Vector2(0.8, 0.85)

@export_group("Karte")
## Breite einer Karte in Pixeln. Wie viele nebeneinander passen, ergibt sich aus der Fensterbreite.
@export var card_width_px: int = 340
## Größe des Kastens um die Formvorschau in Pixeln (Breite, Höhe); die Form steht mittig darin, so
## dass alle Karten gleich aussehen.
@export var preview_box_px: Vector2i = Vector2i(116, 100)
## Breite der Textspalte neben der Form in Pixeln; Namen und Zeilen brechen in dieser Breite um.
@export var text_width_px: int = 190
## Kantenlänge eines Felds in der Formvorschau in Pixeln.
@export var preview_cell_px: int = 16
## Deckkraft der Teile einer gesperrten Karte (0 bis 1); die Zeile mit Schloss und Level bleibt
## voll deckend.
@export var locked_alpha: float = 0.45

@export_group("Texte")
## Zeile, wenn noch kein Rezept gewählt ist.
@export var nothing_selected_text: String = "Wähle ein Rezept."
## Die Barren eines Rezepts; `{count}` Stück.
@export var cost_format: String = "{count} Barren"
## Zeile unter dem Namen; `{cost}` die Barren, `{xp}` die XP-Belohnung.
@export var subtitle_format: String = "{cost} · +{xp} XP"
## Zeile unter dem Namen, wenn das Level noch fehlt (mit Schloss, damit es nicht nur die blasse
## Karte zeigt); `{level}` das benötigte Level, `{cost}` die Barren.
@export var locked_subtitle_format: String = "🔒 ab Lvl {level} · {cost}"
## Größe des Stücks im Raster; `{width}` Spalten, `{height}` Zeilen, `{cells}` belegte Felder.
@export var footprint_format: String = "{width}×{height} · {cells} Felder"
## Dieselbe Zeile für ein Stück mit genau einem Feld; Platzhalter wie `footprint_format`.
@export var footprint_one_format: String = "{width}×{height} · {cells} Feld"
## Zeile unter einem Stück ohne Werte.
@export var no_stats_text: String = "Keine Werte"

@export_group("Sockel")
## Zeile, wenn das Stück Sockel trägt und beim Juwelier geprägt werden kann; `{sockets}` Zahl oder
## Spanne je nach Qualität ("1" oder "1–2").
@export var socket_format: String = "◆ Prägbar: {sockets} Sockel"
## Spanne der Sockel je nach Qualität; `{min}` bei Normal, `{max}` bei der besten Stufe.
@export var socket_range_format: String = "{min}–{max}"
## Zusatz, wenn Extra-Sockel aus Essenzen mehr erlauben (eigene Zeile); `{max}` höchstens so viele
## Sockel.
@export var socket_essence_format: String = "\n   mit Essenz bis {max}"
## Zeile, wenn das Stück keine Sockel trägt (nicht prägbar).
@export var no_sockets_text: String = "Keine Sockel"


## Die Größe der Form im Raster als Text, z. B. "2×3 · 4 Felder". Ein Rahmen belegt nur seine
## Fläche (Daniel 23.11.2026), also zählt nur sie.
func describe_footprint(shape: ItemShape) -> String:
	var cells := shape.get_bonus_cells() if shape.has_bonus_cells() else shape.get_cells()
	var min_cell := cells[0] if not cells.is_empty() else Vector2i.ZERO
	var max_cell := min_cell
	for cell in cells:
		min_cell = Vector2i(mini(min_cell.x, cell.x), mini(min_cell.y, cell.y))
		max_cell = Vector2i(maxi(max_cell.x, cell.x), maxi(max_cell.y, cell.y))
	var bounds := max_cell - min_cell + Vector2i.ONE
	var template := CountText.pick(cells.size(), footprint_one_format, footprint_format)
	return template.format({"width": bounds.x, "height": bounds.y, "cells": cells.size()})


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if card_width_px <= 0:
		problems.append("card_width_px muss größer als 0 sein (ist %d)." % card_width_px)
	if preview_box_px.x <= 0 or preview_box_px.y <= 0:
		problems.append("preview_box_px muss in beiden Richtungen größer als 0 sein.")
	if text_width_px <= 0:
		problems.append("text_width_px muss größer als 0 sein (ist %d)." % text_width_px)
	if preview_cell_px <= 0:
		problems.append("preview_cell_px muss größer als 0 sein (ist %d)." % preview_cell_px)
	if locked_alpha < 0.0 or locked_alpha > 1.0:
		problems.append("locked_alpha muss zwischen 0 und 1 liegen (ist %s)." % locked_alpha)
	if popup_screen_ratio.x <= 0.0 or popup_screen_ratio.x > 1.0:
		problems.append("popup_screen_ratio.x muss zwischen 0 und 1 liegen.")
	if popup_screen_ratio.y <= 0.0 or popup_screen_ratio.y > 1.0:
		problems.append("popup_screen_ratio.y muss zwischen 0 und 1 liegen.")
	var texts: Dictionary[String, String] = {
		"picker_title": picker_title,
		"close_button_text": close_button_text,
		"nothing_selected_text": nothing_selected_text,
		"cost_format": cost_format,
		"subtitle_format": subtitle_format,
		"locked_subtitle_format": locked_subtitle_format,
		"footprint_format": footprint_format,
		"footprint_one_format": footprint_one_format,
		"no_stats_text": no_stats_text,
		"socket_format": socket_format,
		"no_sockets_text": no_sockets_text,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	var placeholders: Dictionary[String, Array] = {
		"cost_format": ["{count}"],
		"subtitle_format": ["{cost}", "{xp}"],
		"locked_subtitle_format": ["{level}", "{cost}"],
		"footprint_format": ["{width}", "{height}", "{cells}"],
		"footprint_one_format": ["{width}", "{height}", "{cells}"],
		"socket_format": ["{sockets}"],
		"socket_range_format": ["{min}", "{max}"],
		"socket_essence_format": ["{max}"],
	}
	for format_name in placeholders:
		for placeholder: String in placeholders[format_name]:
			if not String(get(format_name)).contains(placeholder):
				problems.append("%s braucht den Platzhalter %s." % [format_name, placeholder])
	return problems
