class_name ArchivistUiConfig
extends Resource
## Texte des Archivars: Ansagen, abgewehrte Treffer und die Debug-Sprünge (PRD Boss4_Archivar,
## Abschnitt 13). Die Regeln-Texte kommen in Etappe 9 dazu.

@export_group("Ansagen")
## Beim Kampfbeginn.
@export var opening_announcement: String = "Das Archiv öffnet sich"
## Vor der Wut.
@export var enrage_announcement: String = "Das Archiv schließt sich…"

@export_group("Abgewehrte Treffer")
## Text bei Treffern, solange er an seiner Phasengrenze geschützt ist.
@export var protected_text: String = "Geschützt"
## Text bei Treffern in den Zwischenphasen.
@export var immune_text: String = "Immun"

@export_group("Regeln-Fenster")
## Titel des Fensters.
@export var title: String = "Der Archivar"
## Überschrift des Grundangriffs.
@export var bolt_heading: String = "Runengeschoss"
## Beschreibung; Platzhalter `{count}`, `{spread}`, `{damage}`.
@export var bolt_description_format: String = (
	"Ein Fächer aus {count} Geschossen ({spread}°) in deine Richtung. Jeder Treffer "
	+ "macht {damage} Schaden."
)
## Takt einer Phase; Platzhalter `{section}`, `{cooldown}`, `{speed}`.
@export var bolt_phase_format: String = "{section}: alle {cooldown} s, {speed} Einheiten/s"
## Überschrift der Phasen.
@export var phases_heading: String = "Phasen nach Zeit"
## Eine Phase; Platzhalter `{section}`, `{start}`.
@export var phase_format: String = "{section} ab {start}"
## Die Phasengrenzen; Platzhalter `{first}`, `{second}` (Prozent).
@export var floor_format: String = (
	"In Phase 1 sinkt sein Leben nicht unter {first} %, in Phase 2 nicht unter "
	+ "{second} %. Danach prallen Treffer bis zur nächsten Phase ab („Geschützt“)."
)
## Zwischenphasen.
@export
var immune_rule_text: String = "Zwischen den Phasen ist er immun. Fehlschüsse heilen ihn nie."
## Überschrift der Wut.
@export var enrage_heading: String = "Wut"
## Die Wut; Platzhalter `{time}`, `{warning}`.
@export var enrage_format: String = (
	"Nach {time} tötet er dich. " + "{warning} s vorher schließt sich das Archiv."
)

@export_group("Debug")
## Ansage nach einem Sprung; Platzhalter `{section}`.
@export var debug_jump_format: String = "Debug: {section}"
## Steht oben links, sobald gesprungen wurde.
@export var debug_run_text: String = "Debug-Lauf"
## Knopf für noch nicht Gebautes; Platzhalter `{name}`, `{stage}`.
@export var coming_format: String = "{name} (kommt in Etappe {stage})"
## Namen der Abschnitte in der Reihenfolge der Sprungliste.
@export var section_names: PackedStringArray = [
	"Phase 1", "Siegel", "Phase 2", "Korridor", "Labyrinth", "Phase 3", "Wut-Test"
]
## So lange ist die Figur nach einem Sprung unverwundbar (Sekunden).
@export var debug_jump_invulnerability_s: float = 1.0


## Der Name eines Abschnitts.
func get_section_name(section: ArchivistSection.Section) -> String:
	return section_names[section]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"opening_announcement": [],
		"enrage_announcement": [],
		"protected_text": [],
		"immune_text": [],
		"title": [],
		"bolt_heading": [],
		"bolt_description_format": ["count", "spread", "damage"],
		"bolt_phase_format": ["section", "cooldown", "speed"],
		"phases_heading": [],
		"phase_format": ["section", "start"],
		"floor_format": ["first", "second"],
		"immune_rule_text": [],
		"enrage_heading": [],
		"enrage_format": ["time", "warning"],
		"debug_jump_format": ["section"],
		"debug_run_text": [],
		"coming_format": ["name", "stage"],
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, get(property_name), templates[property_name]
			)
		)
	if section_names.size() != ArchivistSection.Section.size():
		problems.append("section_names braucht %d Namen." % ArchivistSection.Section.size())
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"debug_jump_invulnerability_s", debug_jump_invulnerability_s
		)
	)
	return problems
