class_name StaffConfig
extends Resource
## Regeln für alle Stäbe (PRD Stäbe/Runen/Passivbaum 4.2): zusätzliche Runenplätze je
## Qualitätsstufe, die Obergrenze und womit ein Spielstand beginnt. Eine Instanz in
## `GameContent.staff_config`.

@export_group("Runenplätze")
## Zusätzliche Plätze für Unterstützungs-Runen je Qualitätsstufe, in der Reihenfolge von
## `ItemQuality.Tier` (Normal, Gut, Erlesen, Meisterwerk, Kunstwerk). Beispiel: [0, 0, 0, 1, 1].
@export var extra_support_slots_by_quality: Array[int] = [0, 0, 0, 1, 1]
## Mehr Plätze für Unterstützungs-Runen trägt kein Stab (mindestens 1). Beispiel: 4.
@export var max_support_slots: int = 4

@export_group("Start")
## Der Stab, mit dem jeder Spielstand beginnt (`ItemDef.id`). Beispiel: "novice_staff". Leer =
## kein Starter-Stab (nur für Tests).
@export var starter_staff_item_id: String = "novice_staff"
## Die Fertigkeits-Rune, die im Starter-Stab steckt (ID im Runen-Katalog).
@export var starter_skill_rune_id: StringName = &""

@export_group("Texte")
## Zeile mit den Runenplätzen eines Stabs (Tooltip, Beute-Seite). Platzhalter: {count} = Plätze für
## Unterstützungs-Runen.
@export var slots_format: String = "Runenplätze: 1 Fertigkeits-Rune, {count} Unterstützungs-Runen"
## Dieselbe Zeile für genau einen Platz. Platzhalter: {count}.
@export var slots_one_format := "Runenplätze: 1 Fertigkeits-Rune, {count} Unterstützungs-Rune"
## Dieselbe Zeile für einen Stab, der seine Plätze würfelt, solange keine Instanz gemeint ist
## (Beute-Seite, Regeln). Platzhalter: {min}, {max}.
@export var slots_range_format: String = (
	"Runenplätze: 1 Fertigkeits-Rune, {min} bis {max} Unterstützungs-Runen " + "(je Stab gewürfelt)"
)
## Zeile mit dem Angriffsschaden eines Stabs (Tooltip, Beute-Seite, Regeln). Platzhalter: {damage}
## (in Prozent des Grundschadens mit Zeichen, z. B. "102 %").
@export var damage_format: String = "Angriffsschaden des Stabs: {damage}"
## Wie `damage_format` für einen Stab ab Qualität Gut: der Schaden mit Qualität und ihr Aufschlag;
## Platzhalter `{damage}` und `{quality}` (Prozent ohne Zeichen), z. B.
## "Angriffsschaden des Stabs: 122,4 % (+20 % Qualität)".
@export
var damage_quality_format: String = "Angriffsschaden des Stabs: {damage} (+{quality} % Qualität)"
## Zeile mit der Eigenschaft eines Stabs. Platzhalter: {name}, {description}.
@export var trait_format: String = "{name}: {description}"


## Die zusätzlichen Plätze dieser Qualitätsstufe (0 für eine Stufe ohne Eintrag).
func get_extra_support_slots(tier: ItemQuality.Tier) -> int:
	if tier < 0 or tier >= extra_support_slots_by_quality.size():
		return 0
	return extra_support_slots_by_quality[tier]


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob der Starter-Stab ein Stab ist, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if extra_support_slots_by_quality.size() != ItemQuality.Tier.size():
		problems.append(
			(
				"extra_support_slots_by_quality braucht %d Einträge (hat %d)."
				% [ItemQuality.Tier.size(), extra_support_slots_by_quality.size()]
			)
		)
	for tier_index in extra_support_slots_by_quality.size():
		if extra_support_slots_by_quality[tier_index] < 0:
			problems.append(
				"extra_support_slots_by_quality[%d] darf nicht negativ sein." % tier_index
			)
	if max_support_slots < 1:
		problems.append("max_support_slots muss mindestens 1 sein (ist %d)." % max_support_slots)
	if String(starter_skill_rune_id).is_empty():
		problems.append("starter_skill_rune_id fehlt.")
	problems.append_array(
		ConfigChecks.find_template_problems("slots_format", slots_format, ["count"])
	)
	problems.append_array(
		ConfigChecks.find_template_problems("slots_one_format", slots_one_format, ["count"])
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"slots_range_format", slots_range_format, ["min", "max"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems("damage_format", damage_format, ["damage"])
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"damage_quality_format", damage_quality_format, ["damage", "quality"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems("trait_format", trait_format, ["name", "description"])
	)
	return problems
