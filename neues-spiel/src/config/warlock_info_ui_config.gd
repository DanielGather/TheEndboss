class_name WarlockInfoUiConfig
extends Resource
## Die Texte des Boss-Regeln-Fensters für den Warlock (Regel 12): Er erklärt jeden Angriff, die
## Phasen, die Wut und die Heilung bei Fehlschuss, damit der Spieler sie nachlesen kann. Die Zahlen
## kommen aus der `WarlockGameplayConfig` (der `WarlockInfoBuilder` setzt sie in die Platzhalter
## `{name}` ein, Dezimalzahlen mit Komma); hier stehen nur die Sätze. Das Fenster ist dasselbe wie
## das der Dungeon-Regeln (`DungeonInfoPopup`): zwei Seiten, "Angriffe" und "Phasen und Wut".

@export_group("Fenster")
## Titel des Fensters.
@export var title: String = "Warlock"
## Knopf im Pausenmenü des Boss-Kampfes.
@export var rules_button_text: String = "Boss-Regeln"

@export_group("Verfügbarkeit")
## Wann ein Angriff kommt, wenn er von Anfang an verfügbar ist.
@export var availability_from_start_text: String = "von Anfang an"
## Wann ein Angriff kommt, wenn er ab einer Phase verfügbar ist; Platzhalter `{min_phase}`.
@export var availability_from_phase_format: String = "ab Phase {min_phase}"
## Wann ein Angriff kommt, wenn er nur in einem Bereich verfügbar ist; `{min_phase}`, `{max_phase}`.
@export var availability_range_format: String = "in Phase {min_phase} bis {max_phase}"
## Hängt an die Verfügbarkeit an: In der Wut sind alle Angriffe frei.
@export var availability_enrage_suffix: String = ", in der Wut immer"
## Die Zeile; Platzhalter `{availability}`.
@export var availability_line_format: String = "Verfügbar: {availability}"

@export_group("Arkankugel")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var orb_heading: String = "Arkankugel"
## Was sie tut; Platzhalter `{cooldown}` (Sekunden zwischen zwei Schüssen).
@export_multiline var orb_description: String = (
	"Alle {cooldown} s zaubert der Warlock und schießt eine lila-blaue Kugel auf die Stelle, an der "
	+ "du beim Abschuss stehst. Die Richtung bleibt danach fest, die Kugel fliegt geradeaus."
)
## Schaden und Flug; Platzhalter `{damage}`, `{speed}` (Einheiten pro Sekunde), `{range}`.
@export_multiline var orb_damage_format: String = (
	"Treffer: {damage} Schaden. Die Kugel fliegt {speed} Einheiten pro Sekunde und verschwindet beim "
	+ "Treffer, nach {range} Einheiten oder am Rand der Arena."
)
## Nur bei mehreren Kugeln; Platzhalter `{count}`, `{spread}` (Grad).
@export
var orb_fan_format: String = "Pro Schuss fliegen {count} Kugeln im Fächer, {spread}° auseinander."
## Nur mit Vorhalten; Platzhalter `{lead}` (Prozent).
@export var orb_lead_format: String = "Der Warlock hält vor und zielt voraus ({lead} %)."

@export_group("Feuerwand")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var wall_heading: String = "Feuerwand"
## Was sie tut; Platzhalter `{telegraph}` (Sekunden), `{width}`, `{speed}`.
@export_multiline var wall_description_format: String = (
	"Der Warlock zaubert, am Rand einer zufälligen Seite (links oder rechts) glüht {telegraph} s lang "
	+ "ein roter Streifen, dann fährt eine Wand über die ganze Höhe der Arena einmal bis zur anderen "
	+ "Seite. Sie ist {width} Einheiten breit und {speed} Einheiten pro Sekunde schnell."
)
## Schaden; Platzhalter `{damage}`.
@export var wall_damage_format: String = "Treffer: {damage} Schaden, höchstens einmal pro Wand."
## Wie man ihr ausweicht.
@export_multiline var wall_dodge_text: String = (
	"Ausweichen geht nur mit Blink durch die Wand hindurch (Leertaste in Richtung der Wand). Der "
	+ "Warlock zaubert sie auch, wenn Blink gerade nicht bereit ist: Spar ihn dir dafür auf."
)
## Nur mit sofortiger erster Wand.
@export var wall_first_text: String = "Die erste Wand kommt sofort, wenn Phase 2 beginnt."
## Nur mit zweiter Wand in Phase 2; Platzhalter `{delay}` (Sekunden).
@export_multiline var wall_second_format: String = (
	"In Phase 2 kommt die Wand zweimal: Die zweite startet {delay} s nach der ersten von der "
	+ "Gegenseite, beide sind dann zugleich unterwegs."
)
## Abklingzeit; Platzhalter `{cooldown}` (Sekunden).
@export var wall_cooldown_format: String = "Abklingzeit: {cooldown} s."

@export_group("Strahlenkreuz")
## Überschrift (zugleich der Name in den Listen der Phasen).
@export var beams_heading: String = "Strahlenkreuz"
## Was es tut; Platzhalter `{count}`, `{active}` (Sekunden), `{telegraph}` (Sekunden).
@export_multiline var beams_description_format: String = (
	"Der Warlock verschwindet, in der Mitte der Arena glüht ein roter Kreis, dann erscheint er "
	+ "dort und {count} Strahlen im gleichen Abstand drehen sich {active} s lang um ihn. "
	+ "Startwinkel und Drehrichtung sind zufällig; dünne Linien zeigen die Startrichtungen "
	+ "{telegraph} s vorher."
)
## Drehtempo; Platzhalter `{speed_start}`, `{speed_end}` (Grad pro Sekunde).
@export_multiline var beams_speed_format: String = (
	"Die Drehung beginnt mit {speed_start}° pro Sekunde und wird bis {speed_end}° pro Sekunde "
	+ "schneller. Lauf im Kreis mit oder spring mit Blink über einen Strahl."
)
## Schaden; Platzhalter `{damage}`, `{hit_cooldown}` (Sekunden), `{inner}` (Einheiten).
@export_multiline var beams_damage_format: String = (
	"Treffer: {damage} Schaden, danach {hit_cooldown} s Schutz; mehrere Strahlen zugleich zählen als "
	+ "ein Treffer. Innerhalb von {inner} Einheiten um den Warlock gibt es keinen Schaden."
)
## Was die Mechanik dir gibt: Der Warlock steht still und lässt sich treffen.
@export_multiline var beams_chance_text: String = (
	"Während sich die Strahlen drehen, steht der Warlock still in der Mitte und lässt sich treffen: "
	+ "Das ist deine Chance auf Schaden."
)
## Nur mit Richtungswechsel; Platzhalter `{change_min}`, `{change_max}` (Sekunden).
@export var beams_direction_change_format: String = (
	"Zu einem zufälligen Zeitpunkt zwischen Sekunde {change_min} und {change_max} wechselt die "
	+ "Drehrichtung einmal."
)
## Nur wenn die Wut die Drehung beschleunigt; Platzhalter `{factor}`.
@export var beams_enrage_speed_format: String = "In der Wut dreht es sich ×{factor} schneller."
## Nur wenn der Warlock in der Wut weniger Schaden nimmt; Platzhalter `{percent}`.
@export var beams_enrage_defense_format: String = (
	"In der Wut nimmt der Warlock {percent} % weniger Schaden," + " solange das Kreuz läuft."
)
## Nur bei mehr Schaden am Warlock; Platzhalter `{factor}`.
@export var beams_boss_multiplier_format: String = "Er nimmt dabei {factor}-fachen Schaden."
## Wann der Warlock nicht treffbar ist.
@export_multiline var beams_untargetable_text: String = (
	"Beim Verschwinden und solange der Kreis allein glüht, ist der Warlock nicht treffbar: Feuerbälle "
	+ "fliegen durch (sie zählen als Fehlschuss), und er macht keinen Kontaktschaden."
)
## Abklingzeit; Platzhalter `{cooldown}` (Sekunden).
@export var beams_cooldown_format: String = "Abklingzeit: {cooldown} s."

@export_group("Phasen")
## Überschrift des Abschnitts.
@export var phases_heading: String = "Phasen"
## Phase 1; Platzhalter `{phase2_pct}` (Leben in Prozent), `{attacks}`.
@export var phase_one_format: String = "Phase 1 (volles Leben bis {phase2_pct} %): {attacks}"
## Phase 2; Platzhalter `{phase2_pct}`, `{enrage_pct}`, `{attacks}`.
@export var phase_two_format: String = "Phase 2 ({phase2_pct} % bis {enrage_pct} %): {attacks}"
## Wut; Platzhalter `{enrage_pct}`, `{attacks}`.
@export var phase_enrage_format: String = "Wut (ab {enrage_pct} % Leben): {attacks}"
## Trenner der Namen in der Liste.
@export var attack_separator: String = ", "
## Wenn in einer Phase kein Angriff verfügbar ist.
@export var no_attacks_text: String = "keiner"

@export_group("Wut")
## Überschrift des Abschnitts.
@export var enrage_heading: String = "Wut"
## Was die Wut ist; Platzhalter `{enrage_pct}`.
@export_multiline var enrage_description_format: String = (
	"Bei {enrage_pct} % Leben wird der Warlock wütend: Er leuchtet rötlich, die Kamera wackelt kurz, "
	+ "und es bleibt bis zum Ende des Kampfes so. Alle Angriffe sind dann verfügbar, auch die, die "
	+ "sonst erst später oder gar nicht mehr kommen."
)
## Abklingzeiten; Platzhalter `{factor}`.
@export var enrage_cooldown_format: String = "Alle Abklingzeiten sind ×{factor} (kürzer)."
## Zaubertempo; Platzhalter `{factor}`.
@export var enrage_cast_format: String = "Er zaubert mit Tempo ×{factor}."
## Bewegung; Platzhalter `{factor}`.
@export var enrage_movement_format: String = "Er läuft {factor}-mal so schnell."
## Vorwarnzeiten, nur wenn sie sich ändern; Platzhalter `{factor}`.
@export var enrage_telegraph_format: String = "Die Vorwarnzeiten sind ×{factor}."

@export_group("Heilung bei Fehlschuss")
## Überschrift des Abschnitts.
@export var miss_heal_heading: String = "Heilung bei Fehlschuss"
## Was sie tut; Platzhalter `{percent}` (Prozent des vollen Lebens).
@export_multiline var miss_heal_format: String = (
	"Jeder Feuerball, der die Arena verlässt, ohne den Warlock zu treffen, heilt ihn um {percent} % "
	+ "seines Lebens. Das gilt in jeder Phase."
)


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var texts := _get_texts()
	for text_name in texts:
		if texts[text_name].strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	return problems


func _get_texts() -> Dictionary[String, String]:
	return {
		"title": title,
		"rules_button_text": rules_button_text,
		"availability_from_start_text": availability_from_start_text,
		"availability_from_phase_format": availability_from_phase_format,
		"availability_range_format": availability_range_format,
		"availability_enrage_suffix": availability_enrage_suffix,
		"availability_line_format": availability_line_format,
		"orb_heading": orb_heading,
		"orb_description": orb_description,
		"orb_damage_format": orb_damage_format,
		"orb_fan_format": orb_fan_format,
		"orb_lead_format": orb_lead_format,
		"wall_heading": wall_heading,
		"wall_description_format": wall_description_format,
		"wall_damage_format": wall_damage_format,
		"wall_dodge_text": wall_dodge_text,
		"wall_first_text": wall_first_text,
		"wall_second_format": wall_second_format,
		"wall_cooldown_format": wall_cooldown_format,
		"beams_heading": beams_heading,
		"beams_description_format": beams_description_format,
		"beams_speed_format": beams_speed_format,
		"beams_damage_format": beams_damage_format,
		"beams_chance_text": beams_chance_text,
		"beams_direction_change_format": beams_direction_change_format,
		"beams_enrage_defense_format": beams_enrage_defense_format,
		"beams_enrage_speed_format": beams_enrage_speed_format,
		"beams_boss_multiplier_format": beams_boss_multiplier_format,
		"beams_untargetable_text": beams_untargetable_text,
		"beams_cooldown_format": beams_cooldown_format,
		"phases_heading": phases_heading,
		"phase_one_format": phase_one_format,
		"phase_two_format": phase_two_format,
		"phase_enrage_format": phase_enrage_format,
		"attack_separator": attack_separator,
		"no_attacks_text": no_attacks_text,
		"enrage_heading": enrage_heading,
		"enrage_description_format": enrage_description_format,
		"enrage_cooldown_format": enrage_cooldown_format,
		"enrage_cast_format": enrage_cast_format,
		"enrage_movement_format": enrage_movement_format,
		"enrage_telegraph_format": enrage_telegraph_format,
		"miss_heal_heading": miss_heal_heading,
		"miss_heal_format": miss_heal_format,
	}
