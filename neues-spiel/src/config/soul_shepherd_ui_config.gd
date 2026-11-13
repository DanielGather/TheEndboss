class_name SoulShepherdUiConfig
extends Resource
## Texte, Ansagen und Töne des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 10). Das
## Regeln-Fenster (Regel 12) baut der `SoulShepherdInfoBuilder` aus diesen Sätzen und den Zahlen der
## `SoulShepherdGameplayConfig` (Platzhalter `{name}`, Dezimalzahlen mit Komma); vier Seiten:
## Angriffe, Adds und Ziele, Phasen, Ausrüstung. Die Ansagen zeigt die Arena oben in der Mitte.

@export_group("Fenster")
## Titel des Regeln-Fensters.
@export var title: String = "Der Seelenhirte"
## Eine Phase im Takt eines Angriffs; Platzhalter `{phase}`, `{cooldown}` (Sekunden).
@export var phase_cooldown_format: String = "Phase {phase}: alle {cooldown} s"
## Trenner zwischen den Phasen eines Takts.
@export var phase_separator: String = " · "
## Die Zeile mit dem Takt; Platzhalter `{phases}`.
@export var rhythm_format: String = "Takt: {phases}"

@export_group("Knochenspeer")
## Überschrift.
@export var spear_heading: String = "Knochenspeer"
## Was er tut.
@export_multiline var spear_description: String = (
	"Der Boss wirft einen Fächer aus Knochenspeeren in deine Richtung. Die Richtung steht beim Wurf "
	+ "fest, die Speere fliegen geradeaus."
)
## Je Phase; Platzhalter `{phase}`, `{count}`, `{spread}` (Grad), `{cooldown}` (Sekunden).
@export var spear_phase_format: String = (
	"Phase {phase}: {count} Speere im Abstand von {spread}°, " + "alle {cooldown} s"
)
## Schaden und Tempo; Platzhalter `{damage}`, `{speed}`.
@export var spear_damage_format: String = "Treffer: {damage} Schaden. Tempo {speed}."

@export_group("Grabfeld")
## Überschrift.
@export var grave_heading: String = "Grabfeld"
## Was es tut; Platzhalter `{radius}`, `{warning}`, `{active}` (Sekunden).
@export_multiline var grave_description_format: String = (
	"Unter dir erscheint ein Kreis (Radius {radius}): {warning} s Warnung ohne Schaden, dann "
	+ "{active} s aktiv. Bleib nicht stehen."
)
## Schaden; Platzhalter `{damage}`, `{max_zones}`.
@export var grave_damage_format: String = (
	"Treffer: {damage} Schaden, höchstens einmal je Feld. "
	+ "Höchstens {max_zones} Felder zugleich."
)
## Takt in der Seelenernte; Platzhalter `{cooldown}`.
@export var grave_harvest_format: String = "In der Seelenernte alle {cooldown} s."
## Nur wenn das Grabfeld im Käfig pausiert.
@export var grave_cage_text: String = "Solange du im Knochengefängnis sitzt, kommt kein Grabfeld."

@export_group("Knochengefängnis")
## Überschrift.
@export var cage_heading: String = "Knochengefängnis"
## Was es tut; Platzhalter `{cast}` (Sekunden), `{radius}`.
@export_multiline var cage_description_format: String = (
	"Der Boss zaubert {cast} s, dann schließt sich ein Käfig (Radius {radius}) um dich. Du kannst "
	+ "darin laufen, aber nicht hinaus."
)
## Der Einschlag; Platzhalter `{fuse}` (Sekunden), `{damage}`, `{blast_radius}`.
@export_multiline var cage_blast_format: String = (
	"Nach {fuse} s schlägt es ein: {damage} Schaden im Radius {blast_radius}, auch wenn der Käfig "
	+ "schon weg ist."
)
## Die Auswege; Platzhalter `{hp}`.
@export_multiline var cage_escape_format: String = (
	"Auswege: den Käfig zerschießen (Leben {hp}, deine Feuerbälle treffen die Wand) oder "
	+ "hinausblinken. Danach raus aus dem Kreis."
)

@export_group("Seelenflut")
## Überschrift.
@export var flood_heading: String = "Seelenflut"
## Was sie tut; Platzhalter `{telegraph}` (Sekunden), `{width}`, `{speed}`.
@export_multiline var flood_description_format: String = (
	"Ein Streifen am Rand warnt {telegraph} s, dann fährt eine Wand ({width} breit, {speed} "
	+ "Einheiten pro Sekunde) einmal durch die Arena."
)
## Schaden; Platzhalter `{damage}`.
@export
var flood_damage_format: String = "Treffer: {damage} Schaden. Mit Blink springst du hindurch."
## Abstand zum Gefängnis; Platzhalter `{gap}` (Sekunden).
@export var flood_gap_format: String = (
	"Knochengefängnis und Seelenflut beginnen nie innerhalb von " + "{gap} s nacheinander."
)

@export_group("Ziele")
## Überschrift der Regel für Feuerbälle.
@export var targets_heading: String = "Ziele"
## Die Regel.
@export_multiline var targets_text: String = (
	"Dein Feuerball trifft das erste Ziel auf seinem Weg: Boss, Opferseele, Anker, Käfig oder "
	+ "Schildträger. Adds können den Boss abschirmen, der Boss kann eine Seele verdecken."
)
## Ein Fehlschuss heilt diesen Boss nicht.
@export var targets_no_miss_heal_text: String = "Fehlschüsse heilen den Seelenhirten nicht."

@export_group("Opferseele")
## Überschrift.
@export var soul_heading: String = "Opferseele"
## Was sie tut; Platzhalter `{portal}` (Sekunden), `{distance}`, `{speed}`.
@export_multiline var soul_description_format: String = (
	"Am Rand öffnet sich {portal} s lang ein Portal (mindestens {distance} vom Boss), dann schwebt "
	+ "eine Seele mit Tempo {speed} zum Boss. Solange sie lebt, bleibt er stehen."
)
## Leben und Heilung; Platzhalter `{hp}`, `{heal}` (Prozent).
@export_multiline var soul_arrival_format: String = (
	"Leben {hp}. Erreicht sie ihn, heilt er {heal} % seines Lebens und bekommt einen Stapel "
	+ "Seelenhunger."
)
## Die erste; Platzhalter `{first}` (Sekunden).
@export var soul_first_format: String = "Die erste kommt nach {first} s."
## Das Paar; Platzhalter `{delay}` (Sekunden).
@export var soul_pair_format: String = (
	"In Phase 3 öffnet sich {delay} s später ein zweites Portal " + "auf der Gegenseite."
)

@export_group("Seelenhunger")
## Überschrift.
@export var hunger_heading: String = "Seelenhunger"
## Was er tut; Platzhalter `{factor}`, `{bonus}` (Prozent), `{max_stacks}`.
@export_multiline var hunger_format: String = (
	"Je Stapel: Abklingzeiten der Angriffe × {factor}, Knochenspeere {bonus} % schneller. Höchstens "
	+ "{max_stacks} Stapel, sie bleiben den ganzen Kampf."
)

@export_group("Seelenanker")
## Überschrift.
@export var anchor_heading: String = "Seelenanker"
## Leben und Fokus-Regel; Platzhalter `{hp}`, `{regen}` (Sekunden).
@export_multiline var anchor_focus_format: String = (
	"Leben {hp}. Wird ein Anker {regen} s nicht getroffen, heilt er sich ganz: einen nach dem "
	+ "anderen zerstören."
)
## Der Seelenblitz; Platzhalter `{cooldown}` (Sekunden), `{damage}`.
@export var anchor_bolt_format: String = (
	"Jeder lebende Anker schießt alle {cooldown} s einen Seelenblitz ({damage} Schaden) auf "
	+ "dich."
)

@export_group("Schildträger")
## Überschrift.
@export var bearer_heading: String = "Schildträger"
## Was er tut; Platzhalter `{warning}` (Sekunden), `{guard}`.
@export_multiline var bearer_description_format: String = (
	"Nach {warning} s Warnung erscheint ein Ritter und stellt sich zwischen dich und den Boss "
	+ "({guard} vor ihm). Er fängt deine Feuerbälle ab, Berührung macht Schaden."
)
## Leben und Tempo; Platzhalter `{hp}`, `{speed}`.
@export var bearer_stats_format: String = "Leben {hp}, Tempo {speed}."
## Je Phase; Platzhalter `{phase}`, `{cooldown}` (Sekunden), `{max}`.
@export
var bearer_phase_format: String = "Phase {phase}: alle {cooldown} s, höchstens {max} zugleich"

@export_group("Phasen")
## Überschrift.
@export var phases_heading: String = "Phasen"
## Phase 1; Platzhalter `{harvest_one}` (Prozent).
@export var phase_one_format: String = "Phase 1 „Die Herde“: bis {harvest_one} % Leben."
## Phase 2; Platzhalter `{harvest_one}`, `{harvest_two}` (Prozent).
@export var phase_two_format: String = (
	"Phase 2 „Die Fessel“: {harvest_one} % bis {harvest_two} %, dazu Knochengefängnis und "
	+ "Schildträger."
)
## Phase 3; Platzhalter `{harvest_two}` (Prozent).
@export var phase_three_format: String = (
	"Phase 3 „Der Hunger“: ab {harvest_two} %, alles schneller, Seelen im Paar, dazu die "
	+ "Seelenflut."
)
## Der Boss selbst; Platzhalter `{max_hp}`.
@export var boss_hp_format: String = "Der Boss hat {max_hp} Leben, egal wie stark du bist."

@export_group("Seelenernte")
## Überschrift.
@export var harvest_heading: String = "Seelenernte"
## Was sie tut; Platzhalter `{harvest_one}`, `{harvest_two}` (Prozent).
@export_multiline var harvest_description_format: String = (
	"Bei {harvest_one} % und {harvest_two} % Leben teleportiert der Boss in die Mitte und ist immun. "
	+ "Schaden über die Schwelle hinaus verfällt."
)
## Je Ernte; Platzhalter `{number}` (I, II), `{count}`, `{cast}` (Sekunden).
@export var harvest_round_format: String = "Ernte {number}: {count} Anker, Zauber {cast} s."
## Die Namen der beiden Ernten.
@export var harvest_numbers: Array[String] = ["I", "II"]
## Die Gefahr.
@export var harvest_lethal_text: String = (
	"Ist die Zauberleiste voll, stirbst du. " + "Zerstöre vorher alle Anker."
)
## Seelenflut in Ernte II; Platzhalter `{percent}`.
@export var harvest_flood_format: String = (
	"In Ernte II fährt bei {percent} % des Zaubers " + "eine Seelenflut."
)
## Erschöpft; Platzhalter `{exhausted}` (Sekunden), `{bonus}` (Prozent).
@export var harvest_exhausted_format: String = (
	"Alle Anker zerstört: Der Boss ist {exhausted} s erschöpft "
	+ "und nimmt {bonus} % mehr Schaden."
)

@export_group("Berserker")
## Überschrift.
@export var berserk_heading: String = "Berserker"
## Was er tut; Platzhalter `{after}` (Sekunden), `{minutes}`, `{cast}` (Sekunden).
@export_multiline var berserk_format: String = (
	"Nach {minutes} Minuten Kampfzeit zaubert der Boss {cast} s lang einen tödlichen Zauber, den "
	+ "nichts unterbricht. Er wartet, bis eine Seelenernte vorbei ist."
)

@export_group("Ausrüstung")
## Überschrift der Regeln.
@export var scaling_heading: String = "Skalierung"
## Ziele; Platzhalter `{share}` (Prozent).
@export_multiline var scaling_targets_format: String = (
	"Ziele (Seele, Anker, Käfig, Schildträger) bekommen mehr Leben, je mehr Schaden du machst: "
	+ "{share} % deines Vorsprungs gegenüber dem Charakter ohne Ausrüstung."
)
## Mechaniken; Platzhalter `{share}` (Prozent).
@export_multiline var scaling_damage_format: String = (
	"Mechaniken machen mehr Schaden, je mehr Leben du hast: " + "{share} % deines Vorsprungs."
)
## Wenn die Skalierung aus ist.
@export var scaling_off_text: String = "Ziele und Mechaniken wachsen nicht mit deiner Ausrüstung."
## Überschrift der Heilung.
@export var healing_heading: String = "Heilung"
## Seelenkälte; Platzhalter `{percent}`.
@export var healing_cold_format: String = (
	"Seelenkälte: Regeneration und Lebensraub wirken den ganzen Kampf " + "nur zu {percent} %."
)
## Seelenbrand; Platzhalter `{seconds}`, `{percent}`.
@export_multiline var healing_burn_format: String = (
	"Seelenbrand: Nach jedem Treffer einer Mechanik wirkt Heilung {seconds} s lang zusätzlich nur "
	+ "zu {percent} %."
)
## Überschrift der Faktoren dieses Kampfes.
@export var fight_heading: String = "Dieser Kampf"
## Die Faktoren; Platzhalter `{hp_factor}`, `{damage_factor}`, `{healing}` (Prozent).
@export_multiline var fight_format: String = (
	"Ziele haben × {hp_factor} Leben, Mechaniken machen × {damage_factor} Schaden, Heilung "
	+ "{healing} %."
)

@export_group("Ansagen")
## Erscheinen die Ansagen oben in der Mitte? Aus: keine.
@export var announcements_enabled: bool = true
## Ein Portal öffnet sich.
@export var announce_soul: String = "Opferseele!"
## Eine Seelenernte beginnt.
@export var announce_harvest: String = "Seelenernte – zerstöre die Anker!"
## Das Knochengefängnis schließt sich.
@export var announce_cage: String = "Gefangen!"
## Die Seelenflut warnt.
@export var announce_flood: String = "Seelenflut!"
## Der Berserker beginnt.
@export var announce_berserk: String = "Berserker!"

@export_group("Töne")
## Ab diesem Fortschritt (0 bis 1) eines tödlichen Zaubers (Seelenernte, Berserker) erklingt
## einmal der Ton „Zauber fast voll“.
@export var cast_almost_full_fraction: float = 0.8


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts := _get_texts()
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if harvest_numbers.size() != 2:
		problems.append("harvest_numbers braucht zwei Namen (hat %d)." % harvest_numbers.size())
	var fraction := cast_almost_full_fraction
	if not is_finite(fraction) or fraction < 0.0 or fraction > 1.0:
		problems.append(
			"cast_almost_full_fraction muss zwischen 0 und 1 liegen (ist %s)." % fraction
		)
	return problems


func _get_texts() -> Dictionary[String, String]:
	var texts: Dictionary[String, String] = {}
	for property_info in get_property_list():
		var property_name := str(property_info["name"])
		if property_info["type"] != TYPE_STRING or property_name == "resource_name":
			continue
		if not (int(property_info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		texts[property_name] = str(get(property_name))
	return texts
