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

@export_group("Raster")
## Dicke des Rahmens um ein Raster in Pixeln.
@export var grid_border_width_px: int = 2
## Dicke der Rasterlinien zwischen den Zellen in Pixeln.
@export var grid_line_width_px: int = 1
## Farbe der Rasterlinien (`--panel-border`).
@export var grid_line_color: Color = Color("#262e3f")
## Farbe des Rahmens um das Lager (`--panel-border`).
@export var grid_border_color: Color = Color("#262e3f")
## Farbe des Rahmens um das aktive Raster: dessen Items zählen für die Werte
## (`activeGridBorderColor`).
@export var active_grid_border_color: Color = Color("#34d399")

@export_group("Zellfarben")
## Hintergrund einer Zelle, die zu einem Item gehört (`background`).
@export var tile_background: Color = Color("#1e2638")
## Rahmen einer Item-Zelle (`borderColor`).
@export var tile_border_color: Color = Color("#3a4660")
## Dicke dieses Rahmens in Pixeln (`border: 1px`); er liegt innerhalb der Zelle. 0 = kein Rahmen.
@export var tile_border_width_px: int = 1
## Hintergrund aller Zellen des Items unter dem Mauszeiger (`hoverBackground`).
@export var hover_background: Color = Color("#2a3550")
## Rahmen aller Zellen des Items unter dem Mauszeiger (`hoverBorderColor`).
@export var hover_border_color: Color = Color("#7b8fc0")
## Rahmen aller Zellen des per Rechtsklick gewählten Items (`selectedBorderColor`).
@export var selected_border_color: Color = Color("#ffd54f")
## Deckkraft (0 bis 1) des gezogenen Items an seinem alten Platz: Es bleibt blass stehen
## (`draggedOpacity`).
@export var dragged_opacity: float = 0.3

@export_group("Vorschau")
## Zielzellen, wenn das gezogene Item dort passt (`validColor`).
@export var preview_valid_color: Color = Color(76.0 / 255.0, 175.0 / 255.0, 80.0 / 255.0, 0.5)
## Zielzellen, wenn das gezogene Item dort nicht passt (`invalidColor`).
@export var preview_invalid_color: Color = Color(224.0 / 255.0, 92.0 / 255.0, 92.0 / 255.0, 0.5)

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

@export_group("Tooltip")
## Kantenlänge des Symbols neben dem Namen im Tooltip.
@export var tooltip_icon_size_px: int = 24
## Text im Tooltip, wenn alle Werte des Items 0 sind (`noStatsText`).
@export var no_stats_text: String = "Keine Werte"

@export_group("Texte")
## Titel des aktiven Rasters (`GRID_TITLES.active`).
@export var active_grid_title: String = "Aktives Raster (Werte zählen)"
## Titel des Lagers (`GRID_TITLES.storage`).
@export var storage_grid_title: String = "Lager (Reserve, Werte zählen nicht)"
## Hinweis unter den Rastern; `%s` ist der Name der Taste, die `rotate_item` belegt (aus der
## InputMap, nicht fest eingetragen).
@export var hint_format: String = "Item ziehen, um es zu verschieben. Beim Ziehen mit %s drehen."
## Ergänzung des Hinweises, wenn Spiegeln erlaubt ist (`InventoryGridConfig.allow_mirror`); `%s` ist
## der Name der Taste, die `mirror_item` belegt (aus der InputMap).
@export var mirror_hint_format: String = " Mit %s spiegeln."
## Meldung, wenn ein Verschieben abgelehnt wurde; `%s` ist die Meldung der Domain (`GRID_*`).
@export var move_failed_format: String = "Verschieben fehlgeschlagen: %s"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: Maße sind positiv, Rahmen nicht negativ, die
## Vorschau sichtbar und jeder Text gesetzt mit den Platzhaltern, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var positive_sizes: Dictionary[String, int] = {
		"cell_size_px": cell_size_px,
		"drag_icon_size_px": drag_icon_size_px,
		"cell_icon_size_px": cell_icon_size_px,
		"upgrade_badge_font_size_px": upgrade_badge_font_size_px,
		"tooltip_icon_size_px": tooltip_icon_size_px,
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
	}
	for width_name in frame_widths:
		if frame_widths[width_name] < 0:
			problems.append(
				"%s darf nicht negativ sein (ist %d)." % [width_name, frame_widths[width_name]]
			)

	if is_nan(dragged_opacity) or dragged_opacity <= 0.0 or dragged_opacity > 1.0:
		problems.append("dragged_opacity muss in (0, 1] liegen (ist %s)." % dragged_opacity)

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
		"no_stats_text": no_stats_text,
		"hint_format": hint_format,
		"mirror_hint_format": mirror_hint_format,
		"move_failed_format": move_failed_format,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	if not hint_format.contains("%s"):
		problems.append('hint_format braucht den Platzhalter "%s" (die Taste zum Drehen).')
	if not mirror_hint_format.contains("%s"):
		problems.append('mirror_hint_format braucht den Platzhalter "%s" (die Taste zum Spiegeln).')
	if not move_failed_format.contains("%s"):
		problems.append('move_failed_format braucht den Platzhalter "%s" (die Meldung der Domain).')
