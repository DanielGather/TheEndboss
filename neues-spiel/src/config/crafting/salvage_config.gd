class_name SalvageConfig
extends Resource
## Die Regeln des Einschmelzens (PRD Einschmelzen 3.1): Wie viel von den Barren eines
## hergestellten Stücks zurückkommt und welche Essenz ein Stück bringt (eine je Stück): nach dem
## Durchschnitts-Tier seiner Werte (Daniel 08.12.; vorher bestes Tier, PRD Item-Affixe 4.10).
## Welche Barren ein Stück gekostet hat, steht im Rezept, das es herstellt.

@export_group("Rückgabe")
## Anteil der Barren aus dem Rezept des Stücks, je Zutat gerundet (0,2 = 20 %: 3 Barren → 1). Unter
## 1, sonst wäre Herstellen gratis. Ein Stück ohne Rezept (Beute) gibt keine Barren.
@export_range(0.0, 1.0, 0.01) var ingot_refund_share: float = 0.2

@export_group("Essenz je Durchschnitts-Tier")
## Item-ID der Essenz je Durchschnitts-Tier des Stücks (`ItemAffixes.get_average_tier`), Index
## 0 = T1 bis 5 = T6:
## T1 Glorreiche, T2 Überragende, T3 Prächtige, T4 Große, T5 Mittlere, T6 Kleine Essenz.
@export var essence_by_tier: Array[String] = [
	"essence_glorious",
	"essence_superior",
	"essence_splendid",
	"essence_large",
	"essence_medium",
	"essence_small",
]
## Item-ID der Essenz für ein Stück ohne gewürfelte Werte (Stäbe, Rahmen).
@export var essence_without_affixes_item_id: String = "essence_small"
## Item-ID der Essenz für ein Unikat, gleich welches Tier sein Grundwert hat (PRD Boss-Ressourcen
## und Unikate 5.1: eine Glorreiche Essenz).
@export var unique_essence_item_id: String = "essence_glorious"

@export_group("Regeln-Fenster")
## Überschrift der Seite "Einschmelzen" im Regeln-Fenster (Regel 12).
@export var info_heading: String = "Einschmelzen"
## Die Regeln als Zeilen; Platzhalter `{ingots}` (Anteil in Prozent).
@export var info_rules_lines: Array[String] = [
	"Rahmen geben {ingots} % der Barren ihres Rezepts zurück (gerundet).",
	(
		"Ausrüstung, Schmuck und Stäbe haben kein Rezept (sie fallen) und geben nur die Essenz:"
		+ " je besser die Tiers des Stücks im Durchschnitt, desto größer die Essenz (ein halbes"
		+ " Tier zählt zum schlechteren)."
	),
	"Geprägte Relikte gehen verloren.",
	"Passt der Ertrag nicht in Taschen und Lager, wird nichts eingeschmolzen.",
	"Einzeln: Rechtsklick auf ein Stück, dann „Einschmelzen“ im Detail-Fenster.",
	(
		"Viele auf einmal: „Einschmelzen / Verkaufen…“ unter dem Lager, bis zur gewählten"
		+ " Qualität und nur die gewählten Arten (Ausrüstung, Schmuck, Rahmen). Nie"
		+ " dabei sind Stücke mit Relikt und das aktive Raster."
	),
]
## Überschrift der Liste, welche Essenz ein Stück bringt.
@export var info_essence_heading: String = "Essenz je Durchschnitts-Tier des Stücks (eine je Stück)"
## Eine Zeile der Liste; Platzhalter `{tier}` (Zahl) und `{essence}`.
@export var info_essence_format: String = "T{tier}: {essence}"
## Die letzte Zeile der Liste, für Stücke ohne Affixe; Platzhalter `{essence}`.
@export var info_essence_without_affixes_format: String = "Stäbe und Rahmen: {essence}"


## Die Item-ID der Essenz, die ein Stück bringt: nach dem Durchschnitts-Tier seiner Werte
## (`ItemAffixes.get_average_tier`), ohne Werte die für Stäbe und Rahmen.
func get_essence_item_id(item_affixes: ItemAffixes) -> String:
	var tier := item_affixes.get_average_tier() if item_affixes != null else 0
	if tier < 1 or tier > essence_by_tier.size():
		return essence_without_affixes_item_id
	return essence_by_tier[tier - 1]


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Essenzen Materialien sind, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_range_problems("ingot_refund_share", ingot_refund_share, 0.0, 1.0)
	)
	if ingot_refund_share >= 1.0:
		problems.append("ingot_refund_share muss unter 1 liegen (ist %s)." % ingot_refund_share)
	if info_heading.strip_edges().is_empty() or info_essence_heading.strip_edges().is_empty():
		problems.append("info_heading und info_essence_heading dürfen nicht leer sein.")
	if info_rules_lines.is_empty():
		problems.append("info_rules_lines braucht mindestens eine Zeile.")
	if not info_essence_format.contains("{tier}") or not info_essence_format.contains("{essence}"):
		problems.append("info_essence_format braucht {tier} und {essence}.")
	if not info_essence_without_affixes_format.contains("{essence}"):
		problems.append("info_essence_without_affixes_format braucht {essence}.")
	if essence_by_tier.size() != GearAffixDef.TIER_COUNT:
		problems.append(
			(
				"essence_by_tier braucht %d Einträge (hat %d)."
				% [GearAffixDef.TIER_COUNT, essence_by_tier.size()]
			)
		)
	for tier_index in essence_by_tier.size():
		if essence_by_tier[tier_index].strip_edges().is_empty():
			problems.append("Die Essenz für T%d fehlt (essence_by_tier)." % (tier_index + 1))
	if essence_without_affixes_item_id.strip_edges().is_empty():
		problems.append("essence_without_affixes_item_id darf nicht leer sein.")
	if unique_essence_item_id.strip_edges().is_empty():
		problems.append("unique_essence_item_id darf nicht leer sein.")
	return problems


## Alle Essenzen, die das Einschmelzen geben kann (für die Prüfung des Inhalts).
func get_all_essence_item_ids() -> Array[String]:
	var essence_ids: Array[String] = essence_by_tier.duplicate()
	essence_ids.append(essence_without_affixes_item_id)
	essence_ids.append(unique_essence_item_id)
	return essence_ids
