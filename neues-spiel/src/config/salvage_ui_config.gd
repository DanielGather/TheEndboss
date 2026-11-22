class_name SalvageUiConfig
extends Resource
## Die Texte des Einschmelzens (PRD Einschmelzen 3.4, 3.5): Knopf und Rückfrage im
## Verbessern-Fenster. Was zurückkommt, rechnet `ItemSalvage` mit der `SalvageConfig`; hier steht
## nur, wie es dasteht.

@export_group("Einzeln")
## Knopf im Verbessern-Fenster, vor "Zerstören".
@export var salvage_button: String = "Einschmelzen"
## Erste Zeile der Rückfrage; Platzhalter `{name}` (Name des Items).
@export var confirm_format: String = "{name} einschmelzen? Du bekommst:"
## Hinweis der Rückfrage, wenn das Stück verbessert ist.
@export var upgrade_not_refunded: String = "Upgrade-Stufen werden nicht erstattet."
## Hinweis der Rückfrage, wenn das Stück geprägte Relikte trägt; Platzhalter `{count}`.
@export var relics_lost_format: String = "Trägt {count} Relikt(e), die verloren gehen."
## Knopf der Rückfrage, der einschmilzt.
@export var confirm_button: String = "Ja, einschmelzen"
## Knopf der Rückfrage, der das Stück behält.
@export var cancel_button: String = "Abbrechen"
## Meldung nach dem Einschmelzen; Platzhalter `{yield}` (der Ertrag in einer Zeile).
@export var done_format: String = "Eingeschmolzen: {yield}"

@export_group("Ertrag")
## Eine Zeile Material (Barren oder Essenz); Platzhalter `{count}` und `{name}`.
@export var material_format: String = "{count}× {name}"
## Eine Zeile Berufs-XP; Platzhalter `{xp}` und `{skill}`.
@export var xp_format: String = "+{xp} {skill}-XP"
## Name des Berufs Schmieden in der XP-Zeile.
@export var smithing_name: String = "Schmiede"
## Name des Berufs Juwelier in der XP-Zeile.
@export var jewelcrafting_name: String = "Juwelier"
## Trenner, wenn der Ertrag in einer Zeile steht.
@export var yield_separator: String = ", "


## Der Name eines Berufs in der XP-Zeile.
func get_skill_name(skill_type: Skills.SkillType) -> String:
	if skill_type == Skills.SkillType.JEWELCRAFTING:
		return jewelcrafting_name
	return smithing_name


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var plain_texts: Dictionary[String, String] = {
		"salvage_button": salvage_button,
		"upgrade_not_refunded": upgrade_not_refunded,
		"confirm_button": confirm_button,
		"cancel_button": cancel_button,
		"smithing_name": smithing_name,
		"jewelcrafting_name": jewelcrafting_name,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	var templates: Dictionary[String, Array] = {
		"confirm_format": [confirm_format, ["{name}"]],
		"relics_lost_format": [relics_lost_format, ["{count}"]],
		"done_format": [done_format, ["{yield}"]],
		"material_format": [material_format, ["{count}", "{name}"]],
		"xp_format": [xp_format, ["{xp}", "{skill}"]],
	}
	for template_name in templates:
		var template: String = templates[template_name][0]
		for placeholder: String in templates[template_name][1]:
			if not template.contains(placeholder):
				problems.append("%s braucht %s." % [template_name, placeholder])
	if yield_separator.is_empty():
		problems.append("yield_separator darf nicht leer sein.")
	return problems
