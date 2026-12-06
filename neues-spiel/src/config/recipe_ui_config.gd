class_name RecipeUiConfig
extends Resource
## Die Darstellung der Rezept-Fenster (RECIPE_ICON_UI in recipeUi.config.ts in TheIdle): Größen der
## Rezept-Symbole, dazu Breite der Liste und Abblendung gesperrter Einträge (in der Referenz
## `index.css`). Gemeinsam für Schmelze und Schmiede. Die Rezepte selbst (Freischaltung, Material)
## stehen in den Rezept-Configs, Farben und Abstände der Spalten im Theme (`src/ui/theme.tres`).

@export_group("Symbole")
## Kantenlänge des Symbols in der Rezeptliste links, in Pixeln der Basisauflösung 1920x1080.
@export var list_icon_size_px: int = 36
## Kantenlänge des Symbols oben in der Detail-Spalte (84 - 2 * 6 = 72 px sind das Dreifache eines
## 24-px-Bilds).
@export var detail_icon_size_px: int = 84
## Kantenlänge des Material-Symbols in der Materialliste.
@export var material_icon_size_px: int = 24
## Abstand zwischen dem Rahmen und dem Inhalt des Symbols in Liste und Detail. Hier später ein
## echtes Symbol statt des Item-Bilds einsetzen (siehe `RecipeIcon`).
@export var icon_inset_px: int = 6

@export_group("Liste")
## Breite der Rezeptliste links, in Pixeln der Basisauflösung 1920x1080.
@export var list_width_px: int = 260
## Deckkraft (0 bis 1) eines gesperrten Listeneintrags (das Rezept ist noch nicht freigeschaltet).
@export var locked_entry_opacity: float = 0.55


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for size_name: String in ["list_icon_size_px", "detail_icon_size_px", "material_icon_size_px"]:
		var icon_size: int = get(size_name)
		if icon_size <= 0:
			problems.append("%s muss größer als 0 sein (ist %d)." % [size_name, icon_size])
	if list_width_px <= 0:
		problems.append("list_width_px muss größer als 0 sein (ist %d)." % list_width_px)
	if locked_entry_opacity <= 0.0 or locked_entry_opacity > 1.0:
		problems.append(
			"locked_entry_opacity muss in (0, 1] liegen (ist %s)." % locked_entry_opacity
		)
	if icon_inset_px < 0:
		problems.append("icon_inset_px darf nicht negativ sein (ist %d)." % icon_inset_px)
	elif 2 * icon_inset_px >= mini(list_icon_size_px, detail_icon_size_px):
		problems.append(
			(
				"icon_inset_px (%d) lässt in den kleineren der beiden Rahmen (%d) keinen Platz."
				% [icon_inset_px, mini(list_icon_size_px, detail_icon_size_px)]
			)
		)
	return problems
