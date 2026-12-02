class_name InventoryGridUiConfig
extends Resource
## Darstellung der beiden Raster, aktives Raster und Lager (inventoryGridUi.config.ts in TheIdle:
## `GRID_SIZE_UI`, `GRID_TILE_UI`, `GRID_UPGRADE_UI`, `GRID_TOOLTIP_UI`, `GRID_PREVIEW_UI`, dazu die
## Rahmenwerte aus `.item-grid` in `index.css` und die Titel aus `InventoryGrids.tsx`). Farben und
## Maße stehen hier, nie im Code (Beschluss 40, Regel 8).
##
## Rastergrößen stehen NICHT hier, sondern in der `InventoryGridConfig`, die Formen am Item
## (`GridEquipmentItemDef.shape`), Kosten und Prozente der Upgrades in der `ItemUpgradeConfig`, die
## Texte des Verbessern-Fensters in der `UpgradeUiConfig`. Das Drehen ist die Action `rotate_item`,
## das Wählen die Action `select_item` (Beschlüsse 38 und 39), nicht hier. Den Rahmen des Tooltips
## bestimmt das Theme (`TooltipPanel`); Größe, Position, Abstand zum Zeiger und Rand zum Fenster
## setzt Godot selbst (`maxWidthPx`, `offsetPx`, `screenMarginPx` und `zIndex` entfallen).

@export_group("Zellen")
## Kantenlänge einer Rasterzelle in Pixeln der Basisauflösung 1920x1080 (`cellSizePx`).
@export var cell_size_px: int = 44
## Kantenlänge des Symbols, das beim Ziehen am Mauszeiger hängt (`floatingIconSizePx`).
@export var drag_icon_size_px: int = 28
## Kantenlänge des Symbols in der Zelle eines Items. Die Referenz zeichnet es als Text in
## Schriftgröße, hier ist es ein Bild und hat einen eigenen Wert.
@export var cell_icon_size_px: int = 28

## Wie viel heller der Hintergrund eines Items mit Farbe beim Überfahren wird (0 bis 1, 0,08 = 8 %).
@export var hover_lighten: float = 0.08
## Dauer dieses Aufhellens in Sekunden.
@export var hover_tween_s: float = 0.08
## Radius der abgerundeten Außenecken eines Items in Pixeln.
@export var item_corner_radius_px: int = 4
## Abstand des Items zur Zellkante, nur an den Außenkanten, in Pixeln.
@export var item_gap_px: int = 1
## Wie weit sich die Zellen eines deckenden Items an den Innenkanten überlappen, in Pixeln.
## Verhindert feine Nähte, wenn das Fenster verkleinert wird (1280x720).
@export var item_seam_overlap_px: int = 1

@export_group("Raster")
## Dicke des Rahmens um ein Raster in Pixeln.
@export var grid_border_width_px: int = 2
## Dicke der Rasterlinien zwischen den Zellen in Pixeln.
@export var grid_line_width_px: int = 2
## Farbe der Rasterlinien (`--panel-border`).
@export var grid_line_color: Color = Color("#24382f")
## Farbe des Rahmens um das Lager (`--panel-border`).
@export var grid_border_color: Color = Color("#24382f")
## Farbe des Rahmens um das aktive Raster: dessen Items zählen für die Werte
## (`activeGridBorderColor`).
@export var active_grid_border_color: Color = Color("#10b981")

@export_group("Zellfarben")
## Hintergrund einer Zelle, die zu einem Item gehört (`background`).
@export var tile_background: Color = Color("#2b3a35")
## Rahmen einer Item-Zelle (`borderColor`).
@export var tile_border_color: Color = Color(0.0, 0.0, 0.0, 0.45)
## Dicke dieses Rahmens in Pixeln (`border: 1px`); er liegt innerhalb der Zelle. 0 = kein Rahmen.
@export var tile_border_width_px: int = 2
## Hintergrund aller Zellen des Items unter dem Mauszeiger (`hoverBackground`).
@export var hover_background: Color = Color("#3b4f48")
## Rahmen aller Zellen des Items unter dem Mauszeiger (`hoverBorderColor`).
@export var hover_border_color: Color = Color("#7fd8b4")
## Rahmen aller Zellen des per Rechtsklick gewählten Items (`selectedBorderColor`).
@export var selected_border_color: Color = Color("#ffd54f")
## Deckkraft (0 bis 1) des gezogenen Items an seinem alten Platz: Es bleibt blass stehen
## (`draggedOpacity`).
@export var dragged_opacity: float = 0.3

@export_group("Vorschau")
## Zielzellen, wenn das gezogene Item dort passt (`validColor`).
@export var preview_valid_color: Color = Color(16.0 / 255.0, 185.0 / 255.0, 129.0 / 255.0, 0.33)
## Zielzellen, wenn das gezogene Item dort nicht passt (`invalidColor`).
@export var preview_invalid_color: Color = Color(239.0 / 255.0, 68.0 / 255.0, 68.0 / 255.0, 0.33)

## Zielzellen beim Hineinlegen in eine Tasche und beim Zusammenlegen von Stapeln (blau), wenn es
## geht; geht es nicht, gilt die rote Vorschau.
@export var preview_transfer_color: Color = Color(59.0 / 255.0, 130.0 / 255.0, 246.0 / 255.0, 0.4)

@export_group("Taschen und Stapel")
## Marke oben links an einer Tasche; `%d×%d` sind die Spalten und Zeilen ihres Inneren.
@export var bag_marker_format: String = "▦ %d×%d"
## Marke oben links an einer Station.
@export var station_marker_text: String = "⚒"
## Schriftgröße der Marke in Pixeln.
@export var marker_font_size_px: int = 11
## Schriftgröße der Mengenzahl unten rechts an einem Stapel in Pixeln.
@export var count_font_size_px: int = 14
## Farbe der diagonalen Streifen auf einer Tasche (unterscheidet sie von Ausrüstung).
@export var bag_stripe_color: Color = Color(1.0, 1.0, 1.0, 0.12)
## Abstand der Streifen in Pixeln.
@export var bag_stripe_spacing_px: int = 9
## Breite der Streifen in Pixeln.
@export var bag_stripe_width_px: float = 2.0
## Farbe des inneren Randes einer Tasche, deren Fenster offen ist.
@export var open_bag_border_color: Color = Color("#10b981")
## Breite dieses inneren Randes in Pixeln.
@export var open_bag_border_width_px: int = 2

@export_group("Verbessern-Marke")
## Farbe der "+2"-Marke am Item, sobald es verbessert wurde (`badgeColor`).
@export var upgrade_badge_color: Color = Color("#ffd54f")
## Schriftgröße dieser Marke in Pixeln der Basisauflösung (`badgeFontSizePx`, dort 11 px bei
## einer Grundschrift von 16 px; hier 16 px bei der Grundschrift 24 px des Themes).
@export var upgrade_badge_font_size_px: int = 16
## Farbe des Umrisses um die Marke, damit sie auf jeder Zellfarbe lesbar bleibt (`text-shadow`).
@export var upgrade_badge_outline_color: Color = Color.BLACK
## Dicke dieses Umrisses in Pixeln. 0 = kein Umriss.
@export var upgrade_badge_outline_px: int = 2
## Abstand der Marke zur rechten und zur unteren Kante der Zelle in Pixeln.
@export var upgrade_badge_inset_px: int = 2

@export_group("Sockel")
## Radius eines Sockel-Punkts unten links am Item (PRD_Sockel_Praegen 5.3).
@export var socket_pip_radius_px: int = 4
## Abstand der Mittelpunkte zweier Sockel-Punkte.
@export var socket_pip_spacing_px: int = 11
## Abstand der Punkte vom Rand der Zelle.
@export var socket_pip_inset_px: int = 4
## Runenplatz-Punkte eines Stabs: Anteil der Zellbreite, den der Durchmesser eines Punkts einnimmt
## (über 0, höchstens 1). Beispiel: 0.4 = 40 % der Breite des Stabs.
@export var rune_pip_width_share: float = 0.4
## Lücke zwischen zwei Runenplatz-Punkten in Pixeln (mindestens 0).
@export var rune_pip_gap_px: int = 2
## Stärke der Verbindung zweier Punkte eines 1×2-Relikts.
@export var socket_link_width_px: float = 3.0
## Umriss eines freien Sockels.
@export var socket_free_color: Color = Color(0.9, 0.9, 0.9, 0.85)
## Umriss eines belegten Sockels.
@export var socket_outline_color: Color = Color(0.05, 0.05, 0.08, 0.9)

@export_group("Beschriftung")
## Schriftgröße des Schriftzugs im Item (Prototyp: 11 px bei Grundschrift 16 px; hier bei 24 px).
@export var label_font_size_px: int = 15
## Schriftgröße bei Items mit nur einem Feld.
@export var label_single_cell_font_size_px: int = 13
## Bis zu dieser Zahl von Feldern zeigt das Item seinen Kurznamen (`ItemDef.short_name`), größere
## den vollen Namen.
@export var short_label_max_cells: int = 2
## Farbe des Schriftzugs.
@export var label_color: Color = Color.WHITE
## Farbe des Schattens hinter dem Schriftzug.
@export var label_shadow_color: Color = Color(0.0, 0.0, 0.0, 0.8)
## Versatz des Schattens in Pixeln nach rechts und unten.
@export var label_shadow_offset_px: int = 1

@export_group("Belegt-Anzeige")
## Zeile unter jedem Raster; erst die belegten, dann die vorhandenen Felder.
@export var occupancy_format: String = "Belegt %d / %d Felder"
## Hinter der Belegung des aktiven Rasters, sobald ein Rahmen darin liegt (PRD_Rahmen_Umrandung 4);
## `{framed}` Felder in einer Rahmenfläche, `{total}` alle Felder.
@export var framed_format: String = " · In Rahmen: {framed} / {total}"
## Statt `framed_format`, wenn jedes Feld umrahmt ist; `{percent}` der Bonus auf alle Werte.
@export var full_frame_format: String = " · Raster voll umrahmt: +{percent} % auf alle Werte"

@export_group("Tooltip")
## Kantenlänge des Symbols neben dem Namen im Tooltip.
@export var tooltip_icon_size_px: int = 24
## Breite, ab der eine Zeile im Infokasten umbricht (Beschreibung, Eigenschaften, Fuß), in Pixeln.
## Kürzere Zeilen bleiben so schmal, wie sie sind.
@export var tooltip_max_width_px: int = 360
## Zeile "Kategorie · Größe" im Infokasten; `{category}` und `{size}` (z. B. "2×3").
@export var tooltip_category_format: String = "{category} · {size}"
## Kategorie einer Ausrüstung (Kopf, Brust, Beine, Waffe, Schultern, Hände, Füße).
@export var category_gear_text: String = "Ausrüstung"
## Kategorie von Schmuck (Hals, Ring).
@export var category_jewel_text: String = "Schmuck"
## Kategorie eines Rahmens (Juwelier).
@export var category_frame_text: String = "Rahmen"
## Kategorie von Material (Erz, Barren).
@export var category_material_text: String = "Material"
## Kategorie einer Tasche.
@export var category_bag_text: String = "Tasche"
## Kategorie einer Station.
@export var category_station_text: String = "Station"
## Kategorie eines Relikts.
@export var category_relic_text: String = "Relikt"
## Farbe eines Nachteils im Infokasten (verfluchte Relikte).
@export var tooltip_danger_color: Color = Color("e0464b")
## Hinweis im Infokasten, wenn es mehr Infos gibt; Platzhalter `{key}` (Taste der Aktion
## `tooltip_details`).
@export var tooltip_details_hint_format: String = "{key} halten: mehr Infos"
## Zeile bei einem Stapel; `{count}` Stück liegen da, `{max}` passen auf einen Stapel.
@export var tooltip_stack_format: String = "{count} / {max} im Stapel"
## Zeile bei einer Tasche; `{width}` und `{height}` sind die Innengröße, `{filter}` die erlaubten
## Kategorien.
@export var tooltip_bag_format: String = "Innen {width}×{height} · {filter}"
## Hinweiszeile bei einer Tasche.
@export var tooltip_bag_hint: String = "Doppelklick oder Rechtsklick öffnet"
## Was eine Tasche ohne Filter annimmt.
@export var bag_filter_all_text: String = "Alles"
## Trenner der erlaubten Kategorien.
@export var bag_filter_separator: String = ", "

@export_group("Fenster")
## Knopf zum Umschalten der Öffnen-Art; `%s` ist eine der beiden Beschriftungen unten.
@export var open_mode_button_format: String = "Öffnen als: %s"
## Beschriftung der Art "schwebende Fenster".
@export var open_mode_floating_text: String = "schwebende Fenster"
## Beschriftung der Art "Seitenleiste".
@export var open_mode_sidebar_text: String = "Seitenleiste rechts"
## Ort hinter dem Titel eines Fensters; `%s` ist der Ort ("Lager").
@export var window_location_format: String = "· in %s"
## Abstand eines neuen schwebenden Fensters rechts und oberhalb des Mauszeigers in Pixeln.
@export var window_open_offset_px: Vector2i = Vector2i(18, -30)
## Mindestabstand eines Fensters zum Rand des Bildbereichs in Pixeln.
@export var window_margin_px: int = 8
## Dauer des grünen Aufblinkens eines schon offenen Fensters in Sekunden.
@export var window_flash_duration_s: float = 0.5
## Dauer des Einblendens eines neuen Fensters in Sekunden.
@export var window_open_duration_s: float = 0.12
## Anfangsgröße (Faktor) eines neuen Fensters beim Einblenden; es wächst auf 1.
@export var window_open_start_scale: float = 0.96
## Farbe dieses Aufblinkens (Smaragd).
@export var window_flash_color: Color = Color("#10b981")

@export_group("Kurzmeldung")
## Wie lange eine Kurzmeldung unten in der Mitte sichtbar bleibt, in Sekunden.
@export var toast_duration_s: float = 1.8
## Dauer des Ausblendens in Sekunden.
@export var toast_fade_s: float = 0.2
## Abstand der Kurzmeldung zum unteren Rand in Pixeln.
@export var toast_bottom_margin_px: int = 22
## Text im Tooltip, wenn alle Werte des Items 0 sind (`noStatsText`).
@export var no_stats_text: String = "Keine Werte"

@export_group("Texte")
## Titel des aktiven Rasters (Kopfzeile des festen Fensters).
@export var active_grid_title: String = "Aktives Raster"
## Grauer Zusatz hinter diesem Titel.
@export var active_grid_subtitle: String = "· zählt für Werte"
## Graue Zeile über dem aktiven Raster.
@export var active_grid_caption: String = "Nur Ausrüstung, Schmuck, Rahmen"
## Graue Zeile über dem Innenraster im Fenster einer Tasche.
@export var bag_window_caption: String = "Inhalt"
## Hinweis unter dem Raster einer leeren Tasche (PRD GUI-Untermenüs P7).
@export var bag_empty_hint_text: String = (
	"Die Tasche ist leer – zieh passende Items hinein " + "oder schick sie mit Shift + Klick her."
)
## Dieser Hinweis, wenn die leere Tasche jetzt etwas einsammeln kann; `%s` ist die Beschriftung des
## Knopfs.
@export var bag_empty_collect_format: String = (
	"Die Tasche ist leer – „%s“ holt passende Materialien " + "aus Lager und Taschen."
)
## Hauptaktion einer Tasche, die einsammelt; `{action}` ist die Beschriftung des Knopfs, `{count}`
## die Stückzahl, die hineingeht.
@export var collect_count_format: String = "{action} · {count} Stück"
## Statt dessen, wenn außerhalb der Tasche nichts zum Einsammeln liegt (Knopf gesperrt).
@export var collect_nothing_text: String = "Nichts zum Einsammeln"
## Statt "Alles zusammenführen", wenn keine zwei gleichen Essenzen in der Tasche liegen (gesperrt).
@export var merge_nothing_text: String = "Keine zwei gleichen Essenzen"
## Grund im gesperrten Knopf einer Tasche, wenn darin kein Platz mehr ist.
@export var bag_full_text: String = "Kein Platz in der Tasche"
## Titel des Lagers (Kopfzeile des festen Fensters).
@export var storage_grid_title: String = "Lager"
## Grauer Zusatz hinter dem Lager-Titel; `%d×%d` sind Spalten und Zeilen.
@export var storage_grid_subtitle_format: String = "· %d×%d"
## Graue Zeile über dem Lager.
@export var storage_grid_caption: String = "Alles hier zählt nicht für Werte"
## Hinweis unter den Rastern; `%s` ist der Name der Taste, die `rotate_item` belegt (aus der
## InputMap, nicht fest eingetragen).
@export var hint_format: String = "Item ziehen, um es zu verschieben. Beim Ziehen mit %s drehen."
## Ergänzung des Hinweises, wenn Spiegeln erlaubt ist (`InventoryGridConfig.allow_mirror`); `%s` ist
## der Name der Taste, die `mirror_item` belegt (aus der InputMap).
@export var mirror_hint_format: String = " Mit %s spiegeln."
## Meldung, wenn ein Verschieben abgelehnt wurde; `%s` ist die Meldung der Domain (`GRID_*`).
@export var move_failed_format: String = "Verschieben fehlgeschlagen: %s"
## Kurzmeldung, wenn ein Item in eine Tasche gelegt wurde; `%s` ist ihr Name.
@export var toast_moved_into_format: String = "→ %s"
## Kurzmeldung, wenn nur ein Teil eines Stapels hineinpasste.
@export var toast_partial_text: String = "Nicht alles passte hinein"
## Kurzmeldung nach dem Einsammeln in eine Tasche; `%d` Stück.
@export var toast_collected_format: String = "%d Stück eingesammelt"
## Kurzmeldung, wenn Beute keinen Platz fand; `%d` Stück `%s` (Name) gingen verloren.
@export var toast_loot_lost_format: String = "Lager voll – %d %s verloren"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: Maße sind positiv, Rahmen nicht negativ, die
## Vorschau sichtbar und jeder Text gesetzt mit den Platzhaltern, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if rune_pip_width_share <= 0.0 or rune_pip_width_share > 1.0:
		problems.append(
			"rune_pip_width_share muss über 0 und höchstens 1 sein (ist %s)." % rune_pip_width_share
		)
	if rune_pip_gap_px < 0:
		problems.append("rune_pip_gap_px darf nicht negativ sein (ist %d)." % rune_pip_gap_px)
	var positive_sizes: Dictionary[String, int] = {
		"cell_size_px": cell_size_px,
		"drag_icon_size_px": drag_icon_size_px,
		"cell_icon_size_px": cell_icon_size_px,
		"upgrade_badge_font_size_px": upgrade_badge_font_size_px,
		"tooltip_icon_size_px": tooltip_icon_size_px,
		"tooltip_max_width_px": tooltip_max_width_px,
		"label_font_size_px": label_font_size_px,
		"label_single_cell_font_size_px": label_single_cell_font_size_px,
		"short_label_max_cells": short_label_max_cells,
	}
	for size_name in positive_sizes:
		if positive_sizes[size_name] <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [size_name, positive_sizes[size_name]]
			)

	var frame_widths: Dictionary[String, int] = {
		"grid_border_width_px": grid_border_width_px,
		"grid_line_width_px": grid_line_width_px,
		"tile_border_width_px": tile_border_width_px,
		"upgrade_badge_outline_px": upgrade_badge_outline_px,
		"upgrade_badge_inset_px": upgrade_badge_inset_px,
		"label_shadow_offset_px": label_shadow_offset_px,
		"window_margin_px": window_margin_px,
		"toast_bottom_margin_px": toast_bottom_margin_px,
		"item_corner_radius_px": item_corner_radius_px,
		"item_gap_px": item_gap_px,
		"item_seam_overlap_px": item_seam_overlap_px,
	}
	for width_name in frame_widths:
		if frame_widths[width_name] < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [width_name, frame_widths[width_name]]
			)

	if is_nan(dragged_opacity) or dragged_opacity <= 0.0 or dragged_opacity > 1.0:
		problems.append("dragged_opacity muss in (0, 1] liegen (ist %s)." % dragged_opacity)

	if is_nan(hover_lighten) or hover_lighten < 0.0 or hover_lighten > 1.0:
		problems.append("hover_lighten muss in [0, 1] liegen (ist %s)." % hover_lighten)
	if (
		is_nan(window_open_start_scale)
		or window_open_start_scale <= 0.0
		or window_open_start_scale > 1.0
	):
		problems.append(
			"window_open_start_scale muss in (0, 1] liegen (ist %s)." % window_open_start_scale
		)
	var durations_s: Dictionary[String, float] = {
		"window_flash_duration_s": window_flash_duration_s,
		"window_open_duration_s": window_open_duration_s,
		"hover_tween_s": hover_tween_s,
		"toast_duration_s": toast_duration_s,
		"toast_fade_s": toast_fade_s,
	}
	for duration_name in durations_s:
		if is_nan(durations_s[duration_name]) or durations_s[duration_name] <= 0.0:
			problems.append(
				"%s muss größer als 0 sein (ist %s)." % [duration_name, durations_s[duration_name]]
			)

	# Eine unsichtbare Vorschau ließe den Spieler nicht sehen, ob das Item passt.
	var preview_colors: Dictionary[String, Color] = {
		"preview_valid_color": preview_valid_color,
		"preview_invalid_color": preview_invalid_color,
	}
	for color_name in preview_colors:
		if preview_colors[color_name].a <= 0.0:
			problems.append("%s ist durchsichtig: Die Vorschau wäre nicht zu sehen." % color_name)

	_append_text_problems(problems)
	return problems


func _append_text_problems(problems: Array[String]) -> void:
	var texts: Dictionary[String, String] = {
		"active_grid_title": active_grid_title,
		"storage_grid_title": storage_grid_title,
		"active_grid_subtitle": active_grid_subtitle,
		"active_grid_caption": active_grid_caption,
		"storage_grid_subtitle_format": storage_grid_subtitle_format,
		"storage_grid_caption": storage_grid_caption,
		"no_stats_text": no_stats_text,
		"hint_format": hint_format,
		"mirror_hint_format": mirror_hint_format,
		"move_failed_format": move_failed_format,
		"toast_moved_into_format": toast_moved_into_format,
		"toast_partial_text": toast_partial_text,
		"toast_collected_format": toast_collected_format,
		"bag_window_caption": bag_window_caption,
		"bag_empty_hint_text": bag_empty_hint_text,
		"bag_empty_collect_format": bag_empty_collect_format,
		"collect_count_format": collect_count_format,
		"collect_nothing_text": collect_nothing_text,
		"merge_nothing_text": merge_nothing_text,
		"bag_full_text": bag_full_text,
		"toast_loot_lost_format": toast_loot_lost_format,
		"bag_marker_format": bag_marker_format,
		"station_marker_text": station_marker_text,
		"tooltip_stack_format": tooltip_stack_format,
		"tooltip_bag_format": tooltip_bag_format,
		"tooltip_bag_hint": tooltip_bag_hint,
		"bag_filter_all_text": bag_filter_all_text,
		"category_material_text": category_material_text,
		"category_bag_text": category_bag_text,
		"category_station_text": category_station_text,
		"occupancy_format": occupancy_format,
		"framed_format": framed_format,
		"full_frame_format": full_frame_format,
		"tooltip_category_format": tooltip_category_format,
		"category_gear_text": category_gear_text,
		"category_jewel_text": category_jewel_text,
		"category_frame_text": category_frame_text,
		"open_mode_button_format": open_mode_button_format,
		"open_mode_floating_text": open_mode_floating_text,
		"open_mode_sidebar_text": open_mode_sidebar_text,
		"window_location_format": window_location_format,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if not hint_format.contains("%s"):
		problems.append('hint_format braucht den Platzhalter "%s" (die Taste zum Drehen).')
	if not mirror_hint_format.contains("%s"):
		problems.append('mirror_hint_format braucht den Platzhalter "%s" (die Taste zum Spiegeln).')
	if not toast_moved_into_format.contains("%s"):
		problems.append('toast_moved_into_format braucht den Platzhalter "%s" (den Namen).')
	if not toast_collected_format.contains("%d"):
		problems.append('toast_collected_format braucht den Platzhalter "%d" (die Menge).')
	if not toast_loot_lost_format.contains("%d") or not toast_loot_lost_format.contains("%s"):
		problems.append('toast_loot_lost_format braucht "%d" (Menge) und "%s" (Name).')
	if not bag_empty_collect_format.contains("%s"):
		problems.append('bag_empty_collect_format braucht den Platzhalter "%s" (den Knopf).')
	for placeholder: String in ["{action}", "{count}"]:
		if not collect_count_format.contains(placeholder):
			problems.append("collect_count_format braucht den Platzhalter %s." % placeholder)
	if not bag_marker_format.contains("%d"):
		problems.append('bag_marker_format braucht die Platzhalter "%d" (Spalten und Zeilen).')
	for placeholder: String in ["{count}", "{max}"]:
		if not tooltip_stack_format.contains(placeholder):
			problems.append("tooltip_stack_format braucht den Platzhalter %s." % placeholder)
	for placeholder: String in ["{width}", "{height}", "{filter}"]:
		if not tooltip_bag_format.contains(placeholder):
			problems.append("tooltip_bag_format braucht den Platzhalter %s." % placeholder)
	if bag_stripe_spacing_px <= 0:
		problems.append("bag_stripe_spacing_px muss größer als 0 sein.")
	if not move_failed_format.contains("%s"):
		problems.append('move_failed_format braucht den Platzhalter "%s" (die Meldung der Domain).')
	if not storage_grid_subtitle_format.contains("%d"):
		problems.append(
			'storage_grid_subtitle_format braucht die Platzhalter "%d" (Spalten und Zeilen).'
		)
	if not occupancy_format.contains("%d"):
		problems.append('occupancy_format braucht die Platzhalter "%d" (belegt und vorhanden).')
	for format_name: String in ["open_mode_button_format", "window_location_format"]:
		if not String(get(format_name)).contains("%s"):
			problems.append('%s braucht den Platzhalter "%s".' % [format_name, "%s"])
	for placeholder: String in ["{category}", "{size}"]:
		if not tooltip_category_format.contains(placeholder):
			problems.append("tooltip_category_format braucht den Platzhalter %s." % placeholder)


## Die Kategorie, die der Infokasten für dieses Item nennt (`ItemCategory`): Material, Ausrüstung,
## Schmuck, Rahmen, Tasche oder Station.
func get_category_text(item: ItemDef) -> String:
	return get_kind_text(ItemCategory.of(item))


## Der Name einer Kategorie.
func get_kind_text(kind: ItemCategory.Kind) -> String:
	var texts: Dictionary[ItemCategory.Kind, String] = {
		ItemCategory.Kind.GEAR: category_gear_text,
		ItemCategory.Kind.JEWEL: category_jewel_text,
		ItemCategory.Kind.FRAME: category_frame_text,
		ItemCategory.Kind.MATERIAL: category_material_text,
		ItemCategory.Kind.BAG: category_bag_text,
		ItemCategory.Kind.STATION: category_station_text,
		ItemCategory.Kind.RELIC: category_relic_text,
	}
	return texts.get(kind, category_gear_text)
