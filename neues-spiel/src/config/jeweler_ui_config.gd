class_name JewelerUiConfig
extends Resource
## Die Texte des Juwelier-Station-Fensters (PRD Inventar 5.5): Knöpfe, Rezeptauswahl, Infozeile und
## die Kurzmeldungen. Gruppen-Überschriften und Rahmen-Boni kommen aus der `JewelcraftingUiConfig`,
## Rezepte (Barren, Freischaltung) aus den Rezept-Configs und die Chancen der Qualität aus der
## `QualityConfig`; das Fenster setzt sie nur in diese Texte ein.

@export_group("Knöpfe")
## Holt alle Barren aus Lager und Taschen in die Eingabe.
@export var fill_button_text: String = "Barren einfüllen"
## Hauptaktion: stellt das gewählte Rezept her; `{cost}` seine Barren, z. B. "2 Barren".
@export var craft_format: String = "Herstellen · {cost}"
## Räumt das Fertige ins Lager.
@export var empty_button_text: String = "Fertiges → Lager"
## Tooltip des gesperrten Knopfs zum Leeren.
@export var output_empty_text: String = "Das Fertig-Fach ist leer"

@export_group("Zeilen")
## Knopf, der die Rezeptübersicht öffnet (Maße und Texte der Übersicht: `RecipePickerUiConfig`).
@export var pick_recipe_button_text: String = "Rezept wählen …"
## Infozeile über den Fächern; `{ingots}` Barren beim Juwelier.
@export var stock_format: String = "Beim Juwelier: {ingots} Barren"
## Infozeile, wenn keine Barren beim Juwelier liegen: der nächste Schritt.
@export var empty_hint_text: String = (
	"Der Juwelier ist leer – „Barren einfüllen“ holt deine Barren " + "aus Lager und Taschen."
)
## Zeile bei einem Rahmen statt der Werte (PRD_Rahmen_Umrandung 3.2): `{single}` Bonus eines Typs
## mit einem Wert, `{double}` je Wert eines Typs mit zwei, `{complete}` weiterer Bonus bei voller
## Fläche (je mit Vorzeichen und Prozent, z. B. "+25 %").
@export var frame_bonus_format: String = (
	"Typ gewürfelt: ein Wert {single} · zwei Werte je {double}" + " · volle Fläche {complete}"
)

@export_group("Kurzmeldungen")
## Nach dem Einfüllen; `%d` Barren.
@export var filled_format: String = "%d Barren eingefüllt"
## Nach dem Herstellen eines Stücks mit Qualität; `{item}` Name, `{quality}` Name der Stufe.
@export var crafted_format: String = "{item} – {quality}!"
## Nach dem Herstellen eines Stücks ohne Qualität; `{item}` Name des Stücks.
@export var crafted_normal_format: String = "{item} hergestellt"
## Nach dem Herstellen eines Rahmens; `{item}` Name, `{type}` sein gewürfelter Typ
## (PRD_Rahmen_Umrandung 3.2).
@export var crafted_frame_format: String = "{item} hergestellt – Typ: {type}"
## Nach dem Leeren des Fertig-Fachs; `%d` Stück.
@export var emptied_format: String = "%d Stück ins Lager"
## Wenn kein Platz im Fertig-Fach ist.
@export var output_full_text: String = "Fertig-Fach voll – erst leeren"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text gesetzt mit seinen Platzhaltern.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts: Dictionary[String, String] = {
		"fill_button_text": fill_button_text,
		"craft_format": craft_format,
		"empty_button_text": empty_button_text,
		"output_empty_text": output_empty_text,
		"empty_hint_text": empty_hint_text,
		"pick_recipe_button_text": pick_recipe_button_text,
		"stock_format": stock_format,
		"filled_format": filled_format,
		"crafted_format": crafted_format,
		"crafted_normal_format": crafted_normal_format,
		"crafted_frame_format": crafted_frame_format,
		"emptied_format": emptied_format,
		"output_full_text": output_full_text,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	var placeholders: Dictionary[String, Array] = {
		"stock_format": ["{ingots}"],
		"craft_format": ["{cost}"],
		"crafted_format": ["{item}", "{quality}"],
		"crafted_normal_format": ["{item}"],
		"crafted_frame_format": ["{item}", "{type}"],
		"frame_bonus_format": ["{single}", "{double}", "{complete}"],
	}
	for format_name in placeholders:
		for placeholder: String in placeholders[format_name]:
			if not String(get(format_name)).contains(placeholder):
				problems.append("%s braucht den Platzhalter %s." % [format_name, placeholder])
	for format_name: String in ["filled_format", "emptied_format"]:
		if not String(get(format_name)).contains("%d"):
			problems.append('%s braucht den Platzhalter "%%d" (die Menge).' % format_name)
	return problems
