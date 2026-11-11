class_name ForgeUiConfig
extends Resource
## Die Texte des Schmiede-Fensters (PRD Inventar 5.3): Knöpfe, Rezeptliste, Infozeile, Chancenzeile
## und die Kurzmeldungen. Rezepte (Barren, Level) und Chancen stehen in den Rezept-Configs und der
## `ForgeConfig`; das Fenster setzt sie nur in diese Texte ein.

@export_group("Knöpfe")
## Holt alle Barren aus Lager und Taschen in die Eingabe.
@export var fill_button_text: String = "Barren einfüllen"
## Schmiedet das gewählte Rezept.
@export var forge_button_text: String = "Schmieden"
## Räumt das Fertige ins Lager.
@export var empty_button_text: String = "Fertiges → Lager"

@export_group("Rezeptauswahl")
## Knopf, der die Rezeptauswahl öffnet.
@export var pick_recipe_button_text: String = "Rezept wählen …"
## Titel der Rezeptauswahl.
@export var picker_title: String = "Rezept wählen"
## Knopf, der die Rezeptauswahl ohne Wahl schließt.
@export var picker_back_text: String = "Zurück"
## Überschrift einer Gruppe von Rezepten; `{material}` Name des Barrens, aus dem sie gemacht sind.
@export var group_format: String = "{material}"
## Zeile unter einem Rezept; `{xp}` die XP-Belohnung.
@export var reward_format: String = "Belohnung: +{xp} XP"
## Zeile unter einem Rezept ohne Werte.
@export var no_stats_text: String = "Keine Werte"

@export_group("Rezeptliste")
## Knopf eines Rezepts; `{name}` Name des Stücks, `{cost}` die Barren.
@export var recipe_format: String = "{name} · {cost}"
## Die Barren eines Rezepts; `{count}` Stück.
@export var cost_format: String = "{count} Barren"
## Knopf eines Rezepts, dessen Level noch fehlt; `{name}` Name des Stücks, `{level}` Level.
@export var locked_recipe_format: String = "{name} · ab Lvl {level}"

@export_group("Zusatz")
## Beschriftung vor den Zusatz-Knöpfen.
@export var additive_label_text: String = "Zusatz:"
## Knopf für "kein Zusatz".
@export var additive_none_text: String = "Keiner"
## Knopf eines Zusatzes; `{name}` Name, `{count}` Menge im Zusatzfach.
@export var additive_format: String = "{name} ({count})"

@export_group("Wirkung des Zusatzes")
## Überschrift der Wirkung eines gewählten Zusatzes; `{name}` Name des Zusatzes.
@export var additive_effect_heading_format: String = "Wirkung von {name}:"
## Text, wenn kein Zusatz gewählt ist.
@export var additive_effect_none_text: String = "Ohne Zusatz gelten die Grundchancen."
## Eine Zeile der Wirkung; `{quality}` Stufe, `{from}` Chance ohne Zusatz, `{to}` mit Zusatz,
## `{delta}` die Änderung in Prozentpunkten.
@export var additive_change_format: String = "{quality}: {from} → {to} ({delta})"

@export_group("Zeilen")
## Infozeile, wenn noch kein Rezept gewählt ist.
@export var nothing_selected_text: String = "Wähle ein Rezept."
## Infozeile; `{recipe}` das gewählte Rezept (Name und Kosten), `{ingots}` Barren in der Schmiede.
@export var info_format: String = "{recipe} · in der Schmiede: {ingots} Barren"
## Ein Eintrag der Chancenzeile; `{quality}` Name der Stufe, `{percent}` Chance, z. B. "20 %".
@export var chance_format: String = "{quality} {percent}"
## Trennzeichen zwischen den Einträgen der Chancenzeile.
@export var chance_separator: String = " · "

@export_group("Kurzmeldungen")
## Nach dem Einfüllen; `%d` Barren.
@export var filled_format: String = "%d Barren eingefüllt"
## Nach dem Schmieden; `{item}` Name des Stücks, `{quality}` Name der Stufe.
@export var forged_format: String = "{item} – {quality}!"
## Nach dem Schmieden eines Stücks mit Normal-Qualität; `{item}` Name des Stücks.
@export var forged_normal_format: String = "{item} geschmiedet"
## Nach dem Leeren des Fertig-Fachs; `%d` Stück.
@export var emptied_format: String = "%d Stück ins Lager"
## Wenn kein Platz im Fertig-Fach ist.
@export var output_full_text: String = "Fertig-Fach voll – erst leeren"


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text gesetzt mit seinen Platzhaltern.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts: Dictionary[String, String] = {
		"fill_button_text": fill_button_text,
		"additive_effect_heading_format": additive_effect_heading_format,
		"additive_effect_none_text": additive_effect_none_text,
		"additive_change_format": additive_change_format,
		"pick_recipe_button_text": pick_recipe_button_text,
		"picker_title": picker_title,
		"picker_back_text": picker_back_text,
		"group_format": group_format,
		"reward_format": reward_format,
		"no_stats_text": no_stats_text,
		"forge_button_text": forge_button_text,
		"empty_button_text": empty_button_text,
		"recipe_format": recipe_format,
		"cost_format": cost_format,
		"locked_recipe_format": locked_recipe_format,
		"additive_label_text": additive_label_text,
		"additive_none_text": additive_none_text,
		"additive_format": additive_format,
		"nothing_selected_text": nothing_selected_text,
		"info_format": info_format,
		"chance_format": chance_format,
		"chance_separator": chance_separator,
		"filled_format": filled_format,
		"forged_format": forged_format,
		"forged_normal_format": forged_normal_format,
		"emptied_format": emptied_format,
		"output_full_text": output_full_text,
	}
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	var placeholders: Dictionary[String, Array] = {
		"recipe_format": ["{name}", "{cost}"],
		"cost_format": ["{count}"],
		"additive_effect_heading_format": ["{name}"],
		"additive_change_format": ["{quality}", "{from}", "{to}", "{delta}"],
		"group_format": ["{material}"],
		"reward_format": ["{xp}"],
		"locked_recipe_format": ["{name}", "{level}"],
		"additive_format": ["{name}", "{count}"],
		"info_format": ["{recipe}", "{ingots}"],
		"chance_format": ["{quality}", "{percent}"],
		"forged_format": ["{item}", "{quality}"],
		"forged_normal_format": ["{item}"],
	}
	for format_name in placeholders:
		for placeholder: String in placeholders[format_name]:
			if not String(get(format_name)).contains(placeholder):
				problems.append("%s braucht den Platzhalter %s." % [format_name, placeholder])
	for format_name: String in ["filled_format", "emptied_format"]:
		if not String(get(format_name)).contains("%d"):
			problems.append('%s braucht den Platzhalter "%%d" (die Menge).' % format_name)
	return problems
