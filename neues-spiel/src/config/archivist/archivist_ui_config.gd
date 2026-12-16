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
## Vor einem Zeichen.
@export var sigil_announcement: String = "Merk dir das Zeichen"
## Wenn die Kristalle wachsen.
@export var crystal_announcement: String = "Welches Zeichen?"
## Bei einem Arena-Schlag.
@export var strike_announcement: String = "Der Boden zerbricht!"
## Wenn alle Platten reißen.
@export var escape_announcement: String = "Die Arena stürzt ein!"
## Am Anfang des Korridors.
@export var corridor_announcement: String = "Lauf!"
## Am Anfang des Labyrinths.
@export var maze_announcement: String = "Finde den Ausgang"
## Am Anfang von Phase 3.
@export var darkness_announcement: String = "Es wird dunkel…"
## Über einer Laterne, die ein Feuerball zündet.
@export var lantern_text: String = "Entzündet"
## Vor der Wut.
@export var enrage_announcement: String = "Das Archiv schließt sich…"

@export_group("Ansage über der Figur")
## Schriftgröße der Ansage.
@export var announcement_font_size: int = 40
## Abstand ihrer Unterkante über der Mitte der Figur in Einheiten (Lebensbalken bleibt frei).
@export var announcement_offset: float = 64.0
## Mindestabstand zum Bildschirmrand in Einheiten.
@export var announcement_margin: float = 16.0

@export_group("Töne")
## Die Tonleiter der leuchtenden Runenfelder: Halbtöne über dem Grundton, steigend. Längere Folgen
## bleiben auf dem letzten Ton.
@export var rune_semitones: Array[int] = [0, 3, 5, 7, 10, 12]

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
## Text, wenn der richtige Kristall zerbricht.
@export var crystal_right_text: String = "Richtig!"
## Text, wenn ein falscher Kristall zerbricht.
@export var crystal_wrong_text: String = "Falsches Zeichen!"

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
## Überschrift des Zeichens.
@export var sigil_heading: String = "Zeichen merken"
## Beschreibung; Platzhalter `{delay}`, `{count}`, `{window}`, `{hits}`.
@export var sigil_description_format: String = (
	"Er zeigt kurz ein Zeichen über seinem Kopf. {delay} s später wachsen "
	+ "{count} Kristalle mit verschiedenen Zeichen. Zerstöre binnen {window} s "
	+ "den mit dem gezeigten Zeichen: {hits} Feuerbälle, automatische Treffer "
	+ "zählen nicht. Wer einen falschen zerstört oder zu langsam ist, stirbt, "
	+ "auch mit Funkenschild, Phönixfeder und Unverwundbarkeit. Einzelne "
	+ "Treffer auf einen falschen schaden nicht."
)
## Überschrift der zerbrechenden Arena.
@export var collapse_heading: String = "Zerbrechende Arena"
## Beschreibung; Platzhalter `{interval}`, `{count}`, `{warning}`, `{share}`, `{rebuild}`,
## `{plates}`.
@export var collapse_description_format: String = (
	"Nur in Phase 2: Alle {interval} s lässt er {count} Platten reißen. Nach "
	+ "{warning} s fallen sie in den Abgrund. Du läufst nicht hinein, kannst "
	+ "aber darüber hinwegblinken. Ein Sturz kostet {share} % deines maximalen "
	+ "Lebens, auch mit Funkenschild und Unverwundbarkeit, und setzt dich auf "
	+ "die nächste heile Platte. Ab {rebuild} s baut er bei jedem Schlag auch "
	+ "{plates} Platten wieder auf."
)
## Überschrift des Korridors.
@export var corridor_heading: String = "Flucht-Korridor"
## Beschreibung; Platzhalter `{seconds}`, `{void}`, `{share}`.
@export var corridor_description_format: String = (
	"Zwischen Phase 2 und 3 stürzt die Arena ein und du fällst in einen "
	+ "Korridor. Das Bild läuft {seconds} s lang nach rechts. Die Leere am "
	+ "linken Rand kostet {void} % deines maximalen Lebens je Sekunde, auch mit "
	+ "Funkenschild und Unverwundbarkeit. Fliegende Seiten lassen immer eine "
	+ "Lücke, dazu kommen Runen und fallende Bücher, deren Schatten du vorher "
	+ "siehst. Jeder Treffer kostet {share} %."
)
## Überschrift des Labyrinths.
@export var maze_heading: String = "Labyrinth"
## Beschreibung; Platzhalter `{delay}`, `{share}`, `{limit}`.
@export var maze_description_format: String = (
	"Danach suchst du den Ausgang eines Labyrinths, das jedes Mal anders ist. "
	+ "Goldene Wände halten dich und den Blink auf, durch blau-weiße kannst du "
	+ "blinken. Nach {delay} s folgt dir ein Suchstrahl: Jede Berührung kostet "
	+ "{share} %. Wer den Ausgang nicht in {limit} s findet, stirbt."
)
## Überschrift der Dunkelheit.
@export var darkness_heading: String = "Dunkelheit und Laternen"
## Beschreibung; Platzhalter `{player}`, `{boss}`, `{lantern}`, `{count}`, `{burn}`,
## `{cooldown}`.
@export var darkness_description_format: String = (
	"In Phase 3 ist die Arena dunkel. Du siehst nur, was im Licht liegt: um "
	+ "dich ({player} Einheiten), um den Archivar ({boss}) und um brennende "
	+ "Laternen ({lantern}). Ein Feuerball zündet eine der {count} Laternen für "
	+ "{burn} s, ein weiterer füllt ihre Zeit wieder auf. Ist sie erloschen, "
	+ "lässt sie sich {cooldown} s lang nicht zünden. "
	+ "Brennen alle, liegt die ganze Arena im Licht. "
	+ "Runenfelder, Geschosse und die Zeichen der Kristalle erkennst du nur im "
	+ "Licht; ein leuchtendes Runenfeld schimmert auch im Dunkeln schwach, "
	+ "erloschene Laternen glimmen."
)
## Überschrift der Regeln zur Ausrüstung.
@export var equipment_heading: String = "Was deine Ausrüstung bewirkt"
## Sein Wachstum mit der Figur; Platzhalter `{hp}`, `{damage}` (Prozent).
@export var scaling_format: String = (
	"Beim Kampfbeginn misst er deine Stärke: Sein Leben folgt zu {hp} % deinem Schaden, "
	+ "der Schaden seiner Geschosse zu {damage} % deinem Leben."
)
## Statt `scaling_format`, wenn weder Leben noch Schaden mit der Figur wachsen.
@export var fixed_strength_text: String = (
	"Sein Leben und der Schaden seiner Geschosse sind fest. Je stärker deine Ausrüstung, desto "
	+ "leichter wird der Kampf."
)
## Was Prozent-Schaden ist.
@export var percent_rule_text: String = (
	"Prozent-Schaden: Spiegelschild, Siegel, Sturz, Korridor und Suchstrahl kosten einen Anteil "
	+ "deines maximalen Lebens. Der Funkenschild hält das nicht auf."
)
## Was tödlich ist.
@export var lethal_rule_text: String = (
	"Tödlich: Runenfolge, Zeichen, abgelaufene Zeitlimits und die Wut nehmen dir alles. Auch "
	+ "Phönixfeder und Unverwundbarkeit retten nicht."
)
## Was Treffer zählt.
@export var hits_rule_text: String = (
	"Siegel, Kristalle und Laternen zählen Feuerbälle, nicht Schaden. Automatische Treffer "
	+ "zählen dort nicht."
)
## Überschrift der Farben.
@export var colors_heading: String = "Farben"
## Was die Farben bedeuten.
@export var colors_text: String = (
	"Gold zeigt Gefahr. Blau-weiße Wände im Labyrinth lassen deinen Blink durch, goldene halten "
	+ "ihn auf."
)
## Überschrift der Phasen.
@export var phases_heading: String = "Phasen nach Zeit"
## Eine Phase; Platzhalter `{section}`, `{start}`.
@export var phase_format: String = "{section} spätestens ab {start}"
## Die Phasengrenzen; Platzhalter `{first}`, `{second}` (Prozent).
@export var floor_format: String = (
	"In Phase 1 sinkt sein Leben nicht unter {first} %, in Phase 2 nicht unter "
	+ "{second} %. Danach prallen Treffer bis zur nächsten Phase ab („Geschützt“). "
	+ "Ist die Grenze erreicht und eine Runenfolge der Phase geschafft, beginnt der "
	+ "nächste Abschnitt früher; eine laufende Runenfolge und ein Zeichen enden vorher."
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
	for property_name: String in ["announcement_offset", "announcement_margin"]:
		var amount: float = get(property_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(property_name, amount))
	if rune_semitones.is_empty():
		problems.append("rune_semitones braucht mindestens einen Ton.")
	if announcement_font_size < 1:
		problems.append("announcement_font_size ist zu klein.")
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
		"sigil_announcement": [],
		"crystal_announcement": [],
		"strike_announcement": [],
		"crystal_right_text": [],
		"crystal_wrong_text": [],
		"sigil_heading": [],
		"sigil_description_format": ["delay", "count", "window", "hits"],
		"collapse_heading": [],
		"collapse_description_format":
		["interval", "count", "warning", "share", "rebuild", "plates"],
		"escape_announcement": [],
		"corridor_announcement": [],
		"maze_announcement": [],
		"corridor_heading": [],
		"corridor_description_format": ["seconds", "void", "share"],
		"maze_heading": [],
		"maze_description_format": ["delay", "share", "limit"],
		"darkness_announcement": [],
		"lantern_text": [],
		"equipment_heading": [],
		"scaling_format": ["hp", "damage"],
		"fixed_strength_text": [],
		"percent_rule_text": [],
		"lethal_rule_text": [],
		"hits_rule_text": [],
		"colors_heading": [],
		"colors_text": [],
		"darkness_heading": [],
		"darkness_description_format": ["player", "boss", "lantern", "count", "burn", "cooldown"],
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
