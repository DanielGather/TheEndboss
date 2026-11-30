class_name ItemIconConfig
extends Resource
## Das Aussehen der Item-Symbole (COLOR_BY_ICON_REF in ItemIcon.tsx und ICON_IMAGE_FILES in
## itemImages.config.ts in TheIdle, dort fest im Code einkodiert). Ein Eintrag je `icon_ref`:
## Platzhalter-Farbe und optional ein Bild. Ein neues Bild ist nur hier einzutragen und erscheint
## überall (Inventar, Rezeptliste, Material, später Raster und Beute).
##
## Das ist reine Darstellung, kein Spielinhalt: Die Config steht nicht in `GameContent`, `ItemIcon`
## bekommt sie über seinen Export. Dass jedes Item einen Eintrag hat, prüft ein Config-Test.

@export_group("Symbole")
## Ein Eintrag je `icon_ref` (Farbe des Platzhalters, optional ein Bild).
@export var icons: Array[ItemIconDef] = []

@export_group("Formbilder")
## Die Bilder der Ausrüstung, Stäbe und Runen in eigener Datei (ein Eintrag je Item). Ein Eintrag
## in `icons` gewinnt; ein `icon_ref` darf nicht in beiden stehen.
@export var equipment_art: ItemIconConfig

@export_group("Platzhalter")
## Farbe für einen `icon_ref` ohne Eintrag.
@export var fallback_color: Color = Color("#999999")
## Farbe des Rahmens um einen farbigen Platzhalter.
@export var border_color: Color = Color(1.0, 1.0, 1.0, 0.15)
## Breite dieses Rahmens in Pixeln (der Basisauflösung 1920x1080). 0 = kein Rahmen.
@export var border_width_px: int = 1
## Rundung eines eckigen Platzhalters (Ausrüstung oder erzwungen quadratisch) in Pixeln. Ein runder
## Platzhalter (Rohstoff) ist ein Kreis, unabhängig von diesem Wert.
@export var square_corner_radius_px: int = 6


## Der Eintrag zu diesem `icon_ref`, oder null, wenn es keinen gibt.
func get_icon(icon_ref: String) -> ItemIconDef:
	for icon_def in icons:
		if icon_def != null and icon_def.icon_ref == icon_ref:
			return icon_def
	return equipment_art.get_icon(icon_ref) if equipment_art != null else null


## Die Platzhalter-Farbe; ohne Eintrag die Ersatzfarbe.
func get_placeholder_color(icon_ref: String) -> Color:
	var icon_def := get_icon(icon_ref)
	if icon_def == null:
		return fallback_color
	return icon_def.placeholder_color


## Das Bild des Items, oder null, wenn es keins hat (dann zeigt `ItemIcon` den Platzhalter).
func get_texture(icon_ref: String) -> Texture2D:
	var icon_def := get_icon(icon_ref)
	if icon_def == null:
		return null
	return icon_def.texture


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if icons.is_empty():
		problems.append("icons ist leer: ohne Einträge hätte jedes Item die Ersatzfarbe.")
	if border_width_px < 0:
		problems.append("border_width_px darf nicht negativ sein (ist %d)." % border_width_px)
	if square_corner_radius_px < 0:
		problems.append(
			"square_corner_radius_px darf nicht negativ sein (ist %d)." % square_corner_radius_px
		)

	var seen_icon_refs: Dictionary[String, bool] = {}
	for icon_index in icons.size():
		var icon_def := icons[icon_index]
		if icon_def == null:
			problems.append("icons[%d] fehlt." % icon_index)
			continue
		for icon_problem in icon_def.validate():
			problems.append("icons[%d]: %s" % [icon_index, icon_problem])
		if icon_def.icon_ref.is_empty():
			continue
		if seen_icon_refs.has(icon_def.icon_ref):
			problems.append('icon_ref "%s" steht mehrfach in icons.' % icon_def.icon_ref)
		seen_icon_refs[icon_def.icon_ref] = true
	if equipment_art != null:
		for art_problem in equipment_art.validate():
			problems.append("equipment_art: %s" % art_problem)
		for art_def in equipment_art.icons:
			if art_def != null and seen_icon_refs.has(art_def.icon_ref):
				problems.append(
					'icon_ref "%s" steht in icons und in equipment_art.' % art_def.icon_ref
				)
	return problems
