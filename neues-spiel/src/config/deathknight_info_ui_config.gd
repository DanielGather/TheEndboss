class_name DeathknightInfoUiConfig
extends Resource
## Die Texte des Boss-Regeln-Fensters für den Deathknight (Regel 12, PRD Boss2_Deathknight): Es
## erklärt Verfolgen, Sturmangriff, Todesgriff und Frostnova (Seite „Angriffe“), dazu Phasen, Schild
## mit Flächenzauber und die Heilung bei Fehlschuss (Seite „Phasen“). Die Zahlen kommen aus der
## `DeathknightConfig` (der `DeathknightInfoBuilder` setzt sie in die Platzhalter `{name}` ein,
## Dezimalzahlen mit Komma); hier stehen nur die Sätze. Dazu die Ansagen beim Wechsel der Phase.

@export_group("Fenster")
## Titel des Fensters.
@export var title: String = "Deathknight"

@export_group("Verfügbarkeit")
## Wann eine Fähigkeit kommt, wenn sie von Anfang an verfügbar ist.
@export var availability_from_start_text: String = "von Anfang an"
## Wann eine Fähigkeit kommt, wenn sie ab einer Phase verfügbar ist; Platzhalter `{min_phase}`.
@export var availability_from_phase_format: String = "ab Phase {min_phase}"
## Die Zeile; Platzhalter `{availability}`.
@export var availability_line_format: String = "Verfügbar: {availability}"

@export_group("Verfolgen")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var chase_heading: String = "Verfolgen"
## Was er tut; Platzhalter `{speed}` (Einheiten pro Sekunde).
@export_multiline var chase_format: String = (
	"Der Deathknight läuft dir nach ({speed} Einheiten pro Sekunde). Berührst du ihn, nimmst du "
	+ "Schaden. Während seiner Angriffe bleibt er stehen."
)

@export_group("Sturmangriff")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var charge_heading: String = "Sturmangriff"
## Was er tut; Platzhalter `{cooldown}`, `{windup}` (Sekunden), `{distance}`.
@export_multiline var charge_description_format: String = (
	"Alle {cooldown} s bleibt er stehen, und ein roter Streifen in deine Richtung warnt {windup} s "
	+ "lang. Dann stürmt er ihn entlang, bis {distance} weit oder bis zum Rand der Arena."
)
## Schaden; Platzhalter `{damage}`.
@export_multiline var charge_damage_format: String = (
	"Treffer: {damage} Schaden, einmal pro Sturm. Geh zur Seite, die Richtung ändert sich nicht "
	+ "mehr."
)
## Nur mit Wut; Platzhalter `{enrage_pct}` (Prozent Leben), `{min}`, `{max}` (Stürme je Serie),
## `{step}` (Prozent schneller je Sturm).
@export_multiline var charge_enrage_format: String = (
	"Ab {enrage_pct} % Leben stürmt er {min} bis {max} Mal hintereinander und wird jedes Mal "
	+ "schneller (+{step} % je Sturm)."
)

@export_group("Todesgriff")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var grip_heading: String = "Todesgriff"
## Was er tut; Platzhalter `{cooldown}`, `{aim}` (Sekunden).
@export_multiline var grip_description_format: String = (
	"Alle {cooldown} s zielt eine blaue Linie {aim} s lang auf dich, dann hängt seine Kette "
	+ "an dir: Ausweichen geht nicht."
)
## Die Kette; Platzhalter `{pull}` (Einheiten pro Sekunde), `{min_pull}` (Sekunden), `{damage}`
## (Schaden pro Sekunde), `{chain_hp}`.
@export_multiline var grip_hit_format: String = (
	"Sie zieht dich langsam zu ihm ({pull} Einheiten pro Sekunde, mindestens {min_pull} s lang) "
	+ "und macht {damage} Schaden pro Sekunde, solange sie hängt. Erreichst du ihn, bist du tot. "
	+ "Ihr Glied in der Mitte hat {chain_hp} Leben."
)
## Wie man entkommt.
@export_multiline
var grip_escape_text: String = "Mit Blink zerreißt du die Kette, oder du zerschießt ihr Glied."
## Die Fessel in der Wut (Wunsch von Daniel vom 21.11.2026); Platzhalter `{rage}` (Prozent Leben),
## `{min}` und `{max}` (Ketten), `{windup}` (Sekunden), `{charge}` (Schaden des Sturms),
## `{root_hp}` (Leben je Glied).
@export_multiline var grip_rage_format: String = (
	"In der Wut (ab {rage} % Leben) halten dich stattdessen {min} bis {max} Ketten aus dem Boden "
	+ "an Ort und Stelle fest, und er stürmt nach {windup} s auf dich ({charge} Schaden). Jedes "
	+ "Glied hat {root_hp} Leben; ein Blink zerreißt nur eine Kette. Ist der Sturm vorbei, lassen "
	+ "sie los."
)

@export_group("Frostnova")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var nova_heading: String = "Frostnova"
## Was sie tut; Platzhalter `{cooldown}`, `{frozen}` (Prozent der Arena), `{warning}` (Sekunden),
## `{percent}` (Prozent des Lebens), `{hold}` (Sekunden, die das Eis liegt).
@export_multiline var nova_format: String = (
	"Alle {cooldown} s bleibt er stehen, und {frozen} % der Arena färben sich weiß. Nur ein Kreis "
	+ "an einer zufälligen Stelle bleibt frei. Du hast {warning} s, um hineinzulaufen. Wer dann "
	+ "draußen steht, verliert {percent} % seines Lebens. Danach liegt das Eis noch {hold} s: "
	+ "Verlässt du den Kreis, verlierst du sie noch einmal."
)
## Die Frostblitze im Eis; Platzhalter `{count}`, `{percent}` (Prozent des Lebens je Blitz).
@export_multiline var nova_bolts_format: String = (
	"Solange das Eis liegt, fliegen {count} Frostblitze vom Rand auf dich zu. Jeder zielt dorthin, "
	+ "wo du beim Abflug stehst, und nimmt {percent} % deines Lebens."
)

@export_group("Phasen")
## Überschrift.
@export var phases_heading: String = "Phasen"
## Phase 1; Platzhalter `{until_pct}`, `{attacks}`.
@export var phase_one_format: String = "Phase 1 „Die Jagd“: bis {until_pct} % Leben. {attacks}"
## Phase 2; Platzhalter `{until_pct}`, `{attacks}`.
@export var phase_two_format: String = "Phase 2 „Die Kette“: bis {until_pct} % Leben. {attacks}"
## Phase 3; Platzhalter `{attacks}`.
@export var phase_three_format: String = "Phase 3 „Der Winter“: bis zum Ende. {attacks}"
## Trenner zwischen den Namen in den Listen der Phasen.
@export var attack_separator: String = ", "

@export_group("Schild und Flächenzauber")
## Überschrift.
@export var shield_heading: String = "Schild und Flächenzauber"
## Das Schild; Platzhalter `{shield}`.
@export var shield_format: String = (
	"Sein Schild fängt die ersten {shield} Schaden ab, " + "erst dann verliert er Leben."
)
## Nur, wenn das Schild beim Leben wiederkommt; Platzhalter `{thresholds}`.
@export var shield_regen_format: String = "Es kommt bei {thresholds} Leben wieder."
## Trenner zwischen den Schwellen („75 %, 50 %“).
@export var threshold_separator: String = ", "
## Eine Schwelle; Platzhalter `{percent}`.
@export var threshold_format: String = "{percent} %"
## Der Flächenzauber; Platzhalter `{cast}` (Sekunden).
@export_multiline var cast_format: String = (
	"Solange das Schild steht, zaubert er {cast} s lang. Ist der Zauber fertig, bist du tot. Brich "
	+ "das Schild vorher, das unterbricht ihn."
)

@export_group("Heilung")
## Überschrift.
@export var miss_heal_heading: String = "Heilung bei Fehlschuss"
## Platzhalter `{percent}`.
@export var miss_heal_format: String = (
	"Jeder Feuerball, der nichts trifft, heilt ihn " + "um {percent} % seines Lebens."
)

@export_group("Ansagen")
## Ansage, wenn Phase 2 beginnt.
@export var phase_two_announcement: String = "Die Kette"
## Ansage, wenn Phase 3 beginnt.
@export var phase_three_announcement: String = "Der Winter"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"availability_from_phase_format": PackedStringArray(["min_phase"]),
		"availability_line_format": PackedStringArray(["availability"]),
		"chase_format": PackedStringArray(["speed"]),
		"charge_description_format": PackedStringArray(["cooldown", "windup", "distance"]),
		"charge_damage_format": PackedStringArray(["damage"]),
		"charge_enrage_format": PackedStringArray(["enrage_pct", "min", "max", "step"]),
		"grip_description_format": PackedStringArray(["cooldown", "aim"]),
		"grip_hit_format": PackedStringArray(["pull", "min_pull", "damage", "chain_hp"]),
		"grip_rage_format":
		PackedStringArray(["rage", "min", "max", "windup", "charge", "root_hp"]),
		"nova_format": PackedStringArray(["cooldown", "frozen", "warning", "percent", "hold"]),
		"nova_bolts_format": PackedStringArray(["count", "percent"]),
		"phase_one_format": PackedStringArray(["until_pct", "attacks"]),
		"phase_two_format": PackedStringArray(["until_pct", "attacks"]),
		"phase_three_format": PackedStringArray(["attacks"]),
		"shield_format": PackedStringArray(["shield"]),
		"shield_regen_format": PackedStringArray(["thresholds"]),
		"threshold_format": PackedStringArray(["percent"]),
		"cast_format": PackedStringArray(["cast"]),
		"miss_heal_format": PackedStringArray(["percent"]),
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, get(template_name), templates[template_name]
			)
		)
	for text_name: String in [
		"title",
		"availability_from_start_text",
		"chase_heading",
		"charge_heading",
		"grip_heading",
		"grip_escape_text",
		"nova_heading",
		"phases_heading",
		"shield_heading",
		"miss_heal_heading",
		"phase_two_announcement",
		"phase_three_announcement",
	]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	return problems
