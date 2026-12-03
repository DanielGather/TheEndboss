class_name ForgeUiConfig
extends Resource
## Die Texte des Schmiede-Fensters (PRD Inventar 5.3): Knöpfe, Rezeptliste, Infozeile, Chancenzeile
## und die Kurzmeldungen. Rezepte (Barren, Level) und Chancen stehen in den Rezept-Configs und der
## `ForgeConfig`; das Fenster setzt sie nur in diese Texte ein.

@export_group("Knöpfe")
## Holt alle Barren aus Lager und Taschen in die Eingabe.
@export var fill_button_text: String = "Barren einfüllen"
## Hauptaktion: schmiedet das gewählte Rezept; `{cost}` seine Barren, z. B. "3 Barren".
@export var forge_format: String = "Schmieden · {cost}"
## Räumt das Fertige ins Lager.
@export var empty_button_text: String = "Fertiges → Lager"
## Tooltip des gesperrten Knopfs zum Leeren.
@export var output_empty_text: String = "Das Fertig-Fach ist leer"

@export_group("Rezeptauswahl")
## Knopf, der die Rezeptübersicht öffnet (Maße und Texte der Übersicht: `RecipePickerUiConfig`).
@export var pick_recipe_button_text: String = "Rezept wählen …"
## Reihenfolge der Ausrüstungsarten innerhalb einer Barren-Gruppe der Übersicht (PRD GUI-Untermenüs
## 4.6); Arten, die fehlen, stehen dahinter. Bei gleicher Art entscheidet das Level.
@export var slot_order: Array[GridEquipmentItemDef.EquipmentSlot] = [
	GridEquipmentItemDef.EquipmentSlot.HEAD,
	GridEquipmentItemDef.EquipmentSlot.SHOULDERS,
	GridEquipmentItemDef.EquipmentSlot.CHEST,
	GridEquipmentItemDef.EquipmentSlot.HANDS,
	GridEquipmentItemDef.EquipmentSlot.LEGS,
	GridEquipmentItemDef.EquipmentSlot.FEET,
	GridEquipmentItemDef.EquipmentSlot.WEAPON,
]
## Zeile unter dem Namen eines Rezepts; `{slot}` Ausrüstungsart ("Kopf"), `{subtitle}` die Zeile
## der Übersicht mit Kosten und XP bzw. Schloss und Level.
@export var slot_subtitle_format: String = "{slot} · {subtitle}"

@export_group("Zusatz")
## Beschriftung vor den Zusatz-Knöpfen.
@export var additive_label_text: String = "Zusatz:"
## Knopf für "kein Zusatz".
@export var additive_none_text: String = "Keiner"
## Das Zusatzfeld ohne gewählten Zusatz (PRD Essenzen 4); ein Klick öffnet die Auswahl.
@export var additive_slot_empty_text: String = "+ Zusatz wählen"
## Tooltip des Zusatzfelds.
@export
var additive_slot_tooltip: String = "Zusatz für das nächste Schmieden wählen (einer je Schmieden)"
## Abstand zwischen den Einträgen im Pop-up der Zusätze, in Pixeln.
@export var additive_popup_separation_px: int = 10
## Knopf eines Zusatzes; `{name}` Name, `{count}` Menge in Taschen und Lager.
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
## Infozeile über den Fächern; `{ingots}` Barren in der Schmiede.
@export var stock_format: String = "In der Schmiede: {ingots} Barren"
## Infozeile, wenn keine Barren in der Schmiede liegen: der nächste Schritt.
@export var empty_hint_text: String = (
	"Die Schmiede ist leer – „Barren einfüllen“ holt deine Barren " + "aus Lager und Taschen."
)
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
		"forge_format": forge_format,
		"empty_button_text": empty_button_text,
		"output_empty_text": output_empty_text,
		"slot_subtitle_format": slot_subtitle_format,
		"empty_hint_text": empty_hint_text,
		"additive_label_text": additive_label_text,
		"additive_none_text": additive_none_text,
		"additive_slot_empty_text": additive_slot_empty_text,
		"additive_slot_tooltip": additive_slot_tooltip,
		"additive_format": additive_format,
		"stock_format": stock_format,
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
		"additive_effect_heading_format": ["{name}"],
		"additive_change_format": ["{quality}", "{from}", "{to}", "{delta}"],
		"additive_format": ["{name}", "{count}"],
		"stock_format": ["{ingots}"],
		"forge_format": ["{cost}"],
		"slot_subtitle_format": ["{slot}", "{subtitle}"],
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
	if slot_order.has(GridEquipmentItemDef.EquipmentSlot.UNSET):
		problems.append("slot_order darf UNSET nicht enthalten.")
	return problems
