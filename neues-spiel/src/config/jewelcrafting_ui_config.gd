class_name JewelcraftingUiConfig
extends Resource
## Die Texte des Juwelier-Fensters (PRD Juwelier 9.4), nach dem Muster der `SmithingUiConfig`. Die
## Meldungen unter dem Herstellen-Knopf (Level zu niedrig, Material fehlt, Lager voll) kommen aus
## der Domain (`plan_jewelcrafting_craft`, Fehlercodes `JEWELCRAFTING_*`).
##
## Rezepte (Level, XP, Material) stehen in den Rezept-Configs, die Boni am Rahmen (`FrameDef`),
## Farben der Formvorschau in der `FrameUiConfig`, Symbolgrößen in `RecipeUiConfig`.

@export_group("Fenster")
## Titel des Fensters.
@export var panel_title: String = "Juwelier"
## Name des Skills im Abzeichen oben im Fenster.
@export var skill_name: String = "Juwelier"
## Hinweis, solange noch kein Spielstand geladen ist.
@export var not_loaded: String = "Der Spielstand ist noch nicht geladen."
## Hinweis, solange kein Rezept gewählt ist.
@export var nothing_selected: String = "Wähle links einen Rahmen oder Schmuck aus."

@export_group("Katalog")
## Überschriften der Gruppen in der Rezeptliste, in der Reihenfolge von `FrameDef.CatalogGroup`
## (Groß, Klein, Mehrfach). Genau ein Eintrag je Gruppe.
@export var catalog_group_titles: Array[String] = ["Groß", "Klein", "Mehrfach"]
## Überschrift der Gruppe Schmuck (Ringe und Halsketten) in der Rezeptliste. Sie steht vor den
## Rahmen-Gruppen.
@export var jewelry_group_title: String = "Schmuck"

@export_group("Liste")
## Höhe des Rezeptbereichs in Pixeln. Die Liste hat über 20 Rezepte und scrollt in diesem Bereich,
## damit
## das Fenster nicht höher als der Bildschirm wird und das Detail daneben sichtbar bleibt.
@export var list_height_px: int = 640

@export_group("Detail")
## Überschrift über den Werten eines Schmuckstücks (angezeigt in Großbuchstaben).
@export var stats_heading: String = "Werte"
## Überschrift über der Formvorschau (angezeigt in Großbuchstaben).
@export var shape_heading: String = "Form"
## Erklärung unter der Formvorschau: Was Rahmen- und Bonusfelder sind.
@export
var shape_legend: String = "Kupferfarben: Rahmen. Getönt: Bonusfelder, hier legst du Items hinein."
## Überschrift über den Boni (angezeigt in Großbuchstaben).
@export var bonus_heading: String = "Boni"
## Bonus des gewürfelten Typs (PRD_Rahmen_Umrandung 3.2); zuerst `%s` für einen Wert, dann `%s`
## je Wert bei zweien, mit Vorzeichen, z. B. "+25 %".
@export var placement_bonus_format: String = "Typ gewürfelt: ein Wert %s, zwei je %s"
## Vollständigkeitsbonus; `%s` ist der Prozentwert mit Vorzeichen, z. B. "+10 %".
@export var complete_bonus_format: String = "Voll (alle Bonusfelder belegt): weitere %s"
## Anzahl der Bonusfelder; `%d` ist die Zahl.
@export var bonus_cells_format: String = "%d Bonusfelder"
## Hinweis, dass Rahmen nur im aktiven Raster wirken.
@export var active_only_hint: String = "Wirkt nur im aktiven Raster."
## Überschrift über dem benötigten Material (angezeigt in Großbuchstaben).
@export var materials_heading: String = "Materialien"
## Benötigtes Juwelier-Level; `%d` ist das Level.
@export var level_format: String = "Juwelier-Level %d"
## Belohnung; `%d` sind die XP.
@export var reward_format: String = "Belohnung: +%d XP"
## Beschriftung des Knopfs.
@export var craft_button: String = "Herstellen"
## Meldung nach dem Herstellen; zuerst `%s` (Name des Rahmens), dann `%d` (XP).
@export var crafted_format: String = "%s hergestellt, +%d XP."
## Zusatz zur Meldung nach dem Herstellen eines Kunstwerks; `%s` ist der Name des Effekts. Er wird
## hinter `crafted_format` gehängt.
@export var crafted_effect_format: String = "Effekt: %s."


## Die Überschrift dieser Gruppe in der Rezeptliste.
func get_group_title(group: FrameDef.CatalogGroup) -> String:
	return catalog_group_titles[group]


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, und jede Vorlage hat
## die Platzhalter, die der Code einsetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if list_height_px <= 0:
		problems.append("list_height_px muss größer als 0 sein (ist %d)." % list_height_px)
	var plain_texts: Dictionary[String, String] = {
		"panel_title": panel_title,
		"skill_name": skill_name,
		"not_loaded": not_loaded,
		"nothing_selected": nothing_selected,
		"jewelry_group_title": jewelry_group_title,
		"stats_heading": stats_heading,
		"shape_heading": shape_heading,
		"shape_legend": shape_legend,
		"bonus_heading": bonus_heading,
		"active_only_hint": active_only_hint,
		"materials_heading": materials_heading,
		"craft_button": craft_button,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	var number_templates: Dictionary[String, String] = {
		"level_format": level_format,
		"reward_format": reward_format,
		"bonus_cells_format": bonus_cells_format,
	}
	for template_name in number_templates:
		if not number_templates[template_name].contains("%d"):
			problems.append('%s braucht den Platzhalter "%%d".' % template_name)
	var text_templates: Dictionary[String, String] = {
		"placement_bonus_format": placement_bonus_format,
		"complete_bonus_format": complete_bonus_format,
	}
	for template_name in text_templates:
		if not text_templates[template_name].contains("%s"):
			problems.append('%s braucht den Platzhalter "%%s" (den Prozentwert).' % template_name)

	if catalog_group_titles.size() != FrameDef.CatalogGroup.size():
		problems.append(
			(
				"catalog_group_titles braucht genau %d Einträge, einen je Gruppe (ist %d)."
				% [FrameDef.CatalogGroup.size(), catalog_group_titles.size()]
			)
		)
	for title_index in catalog_group_titles.size():
		if catalog_group_titles[title_index].strip_edges().is_empty():
			problems.append("catalog_group_titles[%d] darf nicht leer sein." % title_index)

	if not crafted_effect_format.contains("%s"):
		problems.append('crafted_effect_format braucht den Platzhalter "%s" (Name des Effekts).')

	var name_position := crafted_format.find("%s")
	var xp_position := crafted_format.find("%d")
	if name_position == -1 or xp_position == -1 or name_position > xp_position:
		problems.append('crafted_format braucht erst "%s" (Name) und danach "%d" (XP).')
	return problems
