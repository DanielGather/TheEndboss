class_name ArchivistUiConfig
extends Resource
## Texte des Archivars: Ansagen, abgewehrte Treffer und die Debug-Sprünge (PRD Boss4_Archivar,
## Abschnitt 13). Die Regeln-Texte kommen in Etappe 9 dazu.

@export_group("Ansagen")
## Beim Kampfbeginn.
@export var opening_announcement: String = "Das Archiv öffnet sich"
## Vor einer Runenfolge.
@export var rune_announcement: String = "Der Archivar öffnet das Buch"
## Bei einer Folge, die rückwärts gespielt wird; steht auch über dem Raster.
@export var reverse_announcement: String = "Rückwärts!"
## Vor einem Spiegelschild.
@export var mirror_announcement: String = "Spiegelschild!"
## Vor den Siegeln.
@export var seal_announcement: String = "Brich die Siegel in der richtigen Reihenfolge"
## Vor der Wut.
@export var enrage_announcement: String = "Das Archiv schließt sich…"

@export_group("Abgewehrte Treffer")
## Text bei Treffern, solange er an seiner Phasengrenze geschützt ist.
@export var protected_text: String = "Geschützt"
## Text bei Treffern in den Zwischenphasen.
@export var immune_text: String = "Immun"
## Text bei Treffern im Spiegelschild.
@export var mirror_text: String = "Zurückgeworfen"
## Text bei Treffern auf das richtige Siegel; Platzhalter `{hits}`, `{needed}`.
@export var seal_progress_format: String = "{hits} / {needed}"
## Text, wenn ein Siegel bricht.
@export var seal_broken_text: String = "Gebrochen"
## Text bei einem Treffer auf ein falsches Siegel.
@export var seal_wrong_text: String = "Falsches Siegel!"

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
## Überschrift der Runenfolge.
@export var rune_heading: String = "Runenfolge"
## Beschreibung; Platzhalter `{gather}`.
@export var rune_description_format: String = (
	"Felder eines Rasters leuchten nacheinander auf. Danach explodiert bei jeder "
	+ "Welle alles außer dem nächsten Feld der Folge. Wer nicht darauf steht, "
	+ "stirbt. Das gilt auch mit Funkenschild, Phönixfeder und Unverwundbarkeit. "
	+ "{gather} s nach dem Zeigen kommt die erste Welle. Der Archivar weicht "
	+ "zur Seite, seine Berührung schadet so lange nicht."
)
## Eine Phase; Platzhalter `{section}`, `{size}`, `{length}`, `{gap}`.
@export var rune_phase_format: String = (
	"{section}: {size} × {size} Felder, {length} Schritte, " + "Wellen alle {gap} s"
)
## Rückwärts; Platzhalter `{chance}` (Prozent).
@export var rune_reverse_format: String = (
	"Ab Phase 2 steht bei manchen Folgen „Rückwärts!“ ({chance} %): Dann gilt "
	+ "die Folge von hinten."
)
## Überschrift des Spiegelschilds.
@export var mirror_heading: String = "Spiegelschild"
## Beschreibung; Platzhalter `{announce}`, `{active}`, `{share}`.
@export var mirror_description_format: String = (
	"Nach {announce} s Ansage wehrt er {active} s lang alles ab. Jeder "
	+ "Feuerball, der ihn trifft, kostet dich {share} % deines maximalen Lebens, "
	+ "auch mit Funkenschild und Unverwundbarkeit. Automatische Treffer werden nur "
	+ "abgewehrt."
)
## Überschrift der Siegel.
@export var seal_heading: String = "Siegel"
## Beschreibung; Platzhalter `{count}`, `{hits}`, `{share}`, `{limit}`.
@export var seal_description_format: String = (
	"Zwischen Phase 1 und 2 leuchten {count} Siegel einmal in ihrer Reihenfolge "
	+ "auf. Brich sie in dieser Reihenfolge: Jedes braucht {hits} Feuerbälle, "
	+ "Schaden und automatische Treffer zählen nicht. Ein Treffer auf ein falsches "
	+ "macht alle wieder ganz und kostet {share} % deines maximalen Lebens. Nach "
	+ "{limit} s tötet dich der Archivar."
)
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
@export var immune_rule_text: String = (
	"Zwischen den Phasen ist er immun und du heilst nicht. " + "Fehlschüsse heilen ihn nie."
)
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
		"rune_announcement": [],
		"reverse_announcement": [],
		"mirror_announcement": [],
		"mirror_text": [],
		"seal_announcement": [],
		"seal_progress_format": ["hits", "needed"],
		"seal_broken_text": [],
		"seal_wrong_text": [],
		"seal_heading": [],
		"seal_description_format": ["count", "hits", "share", "limit"],
		"rune_heading": [],
		"rune_description_format": ["gather"],
		"rune_phase_format": ["section", "size", "length", "gap"],
		"rune_reverse_format": ["chance"],
		"mirror_heading": [],
		"mirror_description_format": ["announce", "active", "share"],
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
