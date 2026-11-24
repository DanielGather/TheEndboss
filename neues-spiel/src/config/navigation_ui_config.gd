class_name NavigationUiConfig
extends Resource
## Texte, Symbole und Maße der Seitenleiste, die nicht zu einem Feature gehören (PRD
## UI-Überarbeitung, Etappe 4; neu, ohne Vorbild in TheIdle): die Überschriften der Gruppen und
## die Symbole von Einstellungen, Patchnotes und Beenden. Beschriftung und Symbol der Features
## stehen in ihrem `FeatureEntry`.

@export_group("Gruppen")
## Überschrift der Gruppe mit Boss und Dungeon.
@export var combat_title: String = "Kampf"
## Überschrift der Gruppe mit Charakter, Talenten und Passivbaum.
@export var character_title: String = "Figur"
## Überschrift der Gruppe mit Schmelze, Schmiede und Juwelier.
@export var crafting_title: String = "Handwerk"
## Überschrift der Gruppe mit dem Shop.
@export var trade_title: String = "Handel"
## Überschrift der Gruppe mit dem Profil.
@export var account_title: String = "Konto"

@export_group("Fußleiste")
## Symbol des Knopfes "Einstellungen" (Lucide, weiß; das Theme färbt es ein).
@export var settings_icon: Texture2D = null
## Symbol des Knopfes "Patchnotes".
@export var patch_notes_icon: Texture2D = null
## Symbol des Knopfes "Beenden".
@export var quit_icon: Texture2D = null

@export_group("Maße")
## Breite der Seitenleiste in Pixeln der Basisauflösung (1920 x 1080), vor der UI-Größe.
@export var sidebar_width_px: int = 270


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for title_name: String in [
		"combat_title", "character_title", "crafting_title", "trade_title", "account_title"
	]:
		if str(get(title_name)).strip_edges().is_empty():
			problems.append("%s fehlt." % title_name)
	for icon_name: String in ["settings_icon", "patch_notes_icon", "quit_icon"]:
		if get(icon_name) == null:
			problems.append("%s fehlt." % icon_name)
	if sidebar_width_px <= 0:
		problems.append("sidebar_width_px muss größer als 0 sein (ist %d)." % sidebar_width_px)
	return problems


## Die Überschrift dieser Gruppe.
func get_group_title(group: FeatureEntry.NavGroup) -> String:
	var title := combat_title
	match group:
		FeatureEntry.NavGroup.CHARACTER:
			title = character_title
		FeatureEntry.NavGroup.CRAFTING:
			title = crafting_title
		FeatureEntry.NavGroup.TRADE:
			title = trade_title
		FeatureEntry.NavGroup.ACCOUNT:
			title = account_title
	return title
