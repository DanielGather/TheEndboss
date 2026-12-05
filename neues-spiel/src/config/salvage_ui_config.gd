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
@export var relics_lost_format: String = "Trägt {count} Relikte, die verloren gehen."
## Derselbe Hinweis für genau ein Relikt; Platzhalter `{count}`.
@export var relics_lost_one_format: String = "Trägt {count} Relikt, das verloren geht."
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

@export_group("Massen-Einschmelzen")
## Knopf unter dem Lager, der das Fenster öffnet.
@export var bulk_open_button: String = "Einschmelzen / Verkaufen…"
## Titel des Fensters.
@export var bulk_window_title: String = "Einschmelzen und Verkaufen"
## Beschriftung der Wahl, bis zu welcher Qualität eingeschmolzen wird.
@export var bulk_max_tier_label: String = "Bis Qualität"
## Vorgewählte höchste Qualität (höchstens Erlesen, damit Meisterwerke und Kunstwerke nie aus
## Versehen dabei sind; wählbar sind alle).
@export var bulk_default_max_tier: ItemQuality.Tier = ItemQuality.Tier.GOOD
## Vorgewählte Arten. Rahmen fehlen, damit sie nie aus Versehen dabei sind (Daniel, 24.11.2026).
@export
var bulk_default_kinds: Array[ItemCategory.Kind] = [ItemCategory.Kind.GEAR, ItemCategory.Kind.JEWEL]
## Häkchen, das auch verbesserte Stücke mitnimmt.
@export var bulk_include_upgraded: String = "Auch verbesserte Stücke"
## Hinweis, was nie dabei ist.
@export var bulk_never_note: String = "Nie dabei: Stücke mit Relikt und das aktive Raster."
## Erste Zeile der Vorschau; Platzhalter `{count}` (Zahl der Stücke).
@export var bulk_count_format: String = "{count} Stück aus Lager und Taschen bringen:"
## Vorschau, wenn kein Stück passt.
@export var bulk_nothing: String = "Nichts zum Einschmelzen."
## Knopf, der nachfragt.
@export var bulk_salvage_button: String = "Einschmelzen"
## Rückfrage; Platzhalter `{count}`.
@export var bulk_confirm_format: String = "{count} Stück wirklich einschmelzen? Das ist endgültig."
## Warnung der Rückfrage, wenn Meisterwerke oder Kunstwerke dabei sind; Platzhalter `{count}`.
@export var bulk_valuable_format: String = "Darunter {count} Meisterwerke oder Kunstwerke!"
## Dieselbe Warnung für genau eins; Platzhalter `{count}`.
@export var bulk_valuable_one_format: String = "Darunter {count} Meisterwerk oder Kunstwerk!"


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
		"bulk_open_button": bulk_open_button,
		"bulk_window_title": bulk_window_title,
		"bulk_max_tier_label": bulk_max_tier_label,
		"bulk_include_upgraded": bulk_include_upgraded,
		"bulk_never_note": bulk_never_note,
		"bulk_nothing": bulk_nothing,
		"bulk_salvage_button": bulk_salvage_button,
	}
	for text_name in plain_texts:
		if plain_texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)

	var templates: Dictionary[String, Array] = {
		"confirm_format": [confirm_format, ["{name}"]],
		"relics_lost_format": [relics_lost_format, ["{count}"]],
		"relics_lost_one_format": [relics_lost_one_format, ["{count}"]],
		"done_format": [done_format, ["{yield}"]],
		"material_format": [material_format, ["{count}", "{name}"]],
		"xp_format": [xp_format, ["{xp}", "{skill}"]],
		"bulk_count_format": [bulk_count_format, ["{count}"]],
		"bulk_confirm_format": [bulk_confirm_format, ["{count}"]],
		"bulk_valuable_format": [bulk_valuable_format, ["{count}"]],
		"bulk_valuable_one_format": [bulk_valuable_one_format, ["{count}"]],
	}
	for template_name in templates:
		var template: String = templates[template_name][0]
		for placeholder: String in templates[template_name][1]:
			if not template.contains(placeholder):
				problems.append("%s braucht %s." % [template_name, placeholder])
	if bulk_default_kinds.has(ItemCategory.Kind.FRAME):
		problems.append("bulk_default_kinds darf keine Rahmen enthalten.")
	if bulk_default_max_tier > ItemQuality.Tier.FINE:
		problems.append("bulk_default_max_tier darf höchstens FINE sein.")
	if yield_separator.is_empty():
		problems.append("yield_separator darf nicht leer sein.")
	return problems
