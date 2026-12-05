class_name RelicImprintConfig
extends Resource
## Prägen beim Juwelier (PRD_Sockel_Praegen 6): Mindest-Level, Kosten und Juwelier-XP je Aktion und
## Stufe (Selten; Legendär und Verflucht teilen sich einen Satz), dazu die Texte des Fensters
## „Prägen“. Die Kosten sind Listen, damit später z. B. Eisenbarren dazukommen, ohne Code.

@export_group("Freischaltung")
## Ab diesem Juwelier-Level lässt sich prägen.
@export var min_level: int = 1

@export_group("Prägen")
## Kosten, ein seltenes Relikt zu prägen.
@export var rare_imprint_cost: Array[RecipeInput] = []
## Juwelier-XP für ein seltenes Relikt.
@export var rare_imprint_xp: int = 15
## Kosten, ein legendäres oder verfluchtes Relikt zu prägen.
@export var major_imprint_cost: Array[RecipeInput] = []
## Juwelier-XP für ein legendäres oder verfluchtes Relikt.
@export var major_imprint_xp: int = 40

@export_group("Umprägen")
## Kosten, ein seltenes Relikt umzuprägen (ohne XP).
@export var rare_remint_cost: Array[RecipeInput] = []
## Kosten, ein legendäres oder verfluchtes Relikt umzuprägen (ohne XP).
@export var major_remint_cost: Array[RecipeInput] = []

@export_group("Texte")
## Knopf im Juwelier-Fenster, der das Prägen öffnet.
@export var open_button_text: String = "Prägen…"
## Titel des Fensters.
@export var title: String = "Prägen"
## Überschrift der Item-Liste.
@export var items_heading: String = "Item wählen"
## Schalter: nur Items mit freiem Sockel zeigen.
@export var free_only_text: String = "Nur mit freiem Sockel"
## Überschrift der Relikt-Liste.
@export var relics_heading: String = "Relikt wählen"
## Ohne Relikte im Lager, mit dem nächsten Schritt (PRD GUI-Untermenüs P13, G7).
@export var no_relics_text: String = (
	"Keine Relikte im Lager. Relikte findest du im Dungeon in Silber- und" + " Gold-Truhen."
)
## Ohne Items mit Sockel, mit dem nächsten Schritt (PRD GUI-Untermenüs P13, G7).
@export var no_items_text: String = (
	"Keine Items mit Sockel. Kopf, Schultern, Halskette und Ring haben Sockel – stelle eines in"
	+ " Schmiede oder Juwelier her."
)
## Grund über dem gesperrten Knopf Prägen, solange kein Relikt gewählt ist.
@export var choose_relic_text: String = "Wähle in der Mitte ein Relikt."
## Grund, warum ein Relikt nicht passt; Platzhalter `{count}` (nötige Sockel).
@export var needs_sockets_format: String = "braucht {count} freie Sockel"
## Derselbe Grund bei genau einem nötigen Sockel; Platzhalter `{count}`.
@export var needs_sockets_one_format: String = "braucht {count} freien Sockel"
## Knopf Prägen, solange kein Relikt gewählt ist (ohne Kosten und XP).
@export var imprint_button_text: String = "Prägen"
## Knopf Prägen; Platzhalter `{cost}` und `{xp}`.
@export var imprint_button_format: String = "Prägen ({cost}, +{xp} XP)"
## Knopf Überprägen an einem belegten Sockel.
@export var overwrite_button_text: String = "Überprägen"
## Bestätigung beim Überprägen und Leeren; Platzhalter `{relic}` (Name und Wurf).
@export var destroy_confirm_format: String = "{relic} wird dabei zerstört."
## Knopf: bestätigen.
@export var confirm_button_text: String = "Ja"
## Knopf: abbrechen.
@export var cancel_button_text: String = "Abbrechen"
## Knopf Umprägen an einem belegten Sockel.
@export var remint_button_text: String = "Umprägen…"
## Hinweis beim Umprägen; Platzhalter `{relic}`.
@export var remint_hint_format: String = "Ziel-Item für {relic} wählen"
## Knopf Umprägen zum gewählten Ziel; Platzhalter `{item}` und `{cost}`.
@export var remint_confirm_format: String = "Nach {item} umprägen ({cost})"
## Knopf Leeren an einem belegten Sockel.
@export var clear_button_text: String = "Leeren"
## Kosten als Text je Posten; Platzhalter `{quantity}` und `{item}`.
@export var cost_entry_format: String = "{quantity} {item}"
## Ohne Kosten.
@export var free_text: String = "kostenlos"
## Knopf, der die eingeklappte Zeile mit den Dev-Knöpfen öffnet (nur Debug-Build).
@export var dev_toggle_text: String = "Debug-Werkzeuge"
## Dev-Schalter (nur Debug-Build).
@export var dev_free_text: String = "Dev: Prägen ohne Kosten"
## Dev-Knopf (nur Debug-Build): alle Sockel des gewählten Items leeren.
@export var dev_clear_all_text: String = "Dev: alle Sockel leeren"
## Die Regeln unten im Fenster; Platzhalter `{sockets}` (Sockel-Regel aus der `SocketConfig`).
@export_multiline var rules_format: String = (
	"Sockel: {sockets}. Relikte wirken nur im Dungeon und nur am Item im aktiven Raster. Gleiche"
	+ " Relikte wirken nur einmal (bester Wurf). Umprägen behält den Wurf."
)
## Die Sockel-Regel; Platzhalter `{normal}` und `{masterwork}`.
@export var socket_rule_format: String = (
	"{normal}, ab Meisterwerk {masterwork}; " + "nur Kopf, Schultern, Halskette und Ring"
)


## Kosten des Prägens für ein Relikt dieser Stufe.
func get_imprint_cost(tier: RelicDef.Tier) -> Array[RecipeInput]:
	return rare_imprint_cost if tier == RelicDef.Tier.RARE else major_imprint_cost


## Juwelier-XP des Prägens für ein Relikt dieser Stufe.
func get_imprint_xp(tier: RelicDef.Tier) -> int:
	return rare_imprint_xp if tier == RelicDef.Tier.RARE else major_imprint_xp


## Kosten des Umprägens für ein Relikt dieser Stufe.
func get_remint_cost(tier: RelicDef.Tier) -> Array[RecipeInput]:
	return rare_remint_cost if tier == RelicDef.Tier.RARE else major_remint_cost


## Kosten als Text („5 Kupferbarren“), ohne Posten `free_text`.
func format_cost(cost: Array[RecipeInput], game_content: GameContent) -> String:
	if cost.is_empty():
		return free_text
	var parts: PackedStringArray = []
	for cost_input in cost:
		parts.append(
			cost_entry_format.format(
				{
					"quantity": str(cost_input.quantity),
					"item": game_content.get_display_name(cost_input.item_id)
				}
			)
		)
	return ", ".join(parts)


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_level < 1:
		problems.append("min_level muss mindestens 1 sein (ist %d)." % min_level)
	for xp_name: String in ["rare_imprint_xp", "major_imprint_xp"]:
		if int(get(xp_name)) < 0:
			problems.append("%s darf nicht negativ sein." % xp_name)
	for cost_name: String in [
		"rare_imprint_cost", "major_imprint_cost", "rare_remint_cost", "major_remint_cost"
	]:
		for cost_input: RecipeInput in get(cost_name):
			for problem in cost_input.validate():
				problems.append("%s: %s" % [cost_name, problem])
	for text_name: String in [
		"no_relics_text", "no_items_text", "choose_relic_text", "imprint_button_text"
	]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	var templates := {
		"needs_sockets_format": ["count"],
		"needs_sockets_one_format": ["count"],
		"imprint_button_format": ["cost", "xp"],
		"destroy_confirm_format": ["relic"],
		"remint_hint_format": ["relic"],
		"remint_confirm_format": ["item", "cost"],
		"cost_entry_format": ["quantity", "item"],
		"rules_format": ["sockets"],
		"socket_rule_format": ["normal", "masterwork"],
	}
	for template_name: String in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name,
				String(get(template_name)),
				PackedStringArray(templates[template_name])
			)
		)
	return problems
