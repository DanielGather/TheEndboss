class_name EmberSpiritsConfig
extends AbilityDef
## Die Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3), ein Start-Zauber der gleichnamigen
## Fertigkeits-Rune: Begleiter, die um die Figur schweben und sich von selbst einzeln auf Gegner
## stürzen; mit diesem Stab zaubert die Figur selbst nicht. Die Grundwerte stehen in `AbilityDef`:
## `base_damage_factor` ist der Schaden EINES Stoßes eines Geists als Vielfaches des Basiswerts von
## `attack_damage`, `base_cooldown_ms` der Angriffstakt aller Geister zusammen (ein Wurf; die
## Abklingzeitverringerung verkürzt ihn), `base_range_px` der Umkreis um die Figur, in dem die
## Geister im Dungeon Gegner suchen; `projectile_speed_px` lesen sie nicht (0). Krit und Lebensraub
## kommen aus den Endwerten (Regel 9). Geister können nicht getroffen werden (PRD 10, A1). Die
## Akzentfarbe (Regel 14) trägt die Fertigkeits-Rune (`SkillRuneDef`).

@export_group("Geister")
## So viele Geister hat die Figur ohne Runen (mindestens 1). Beispiel: 2.
@export var spirit_count: int = 2
## Höchstens so viele Geister zugleich, auch mit Runen (feste Obergrenze für Bildzeit und
## Übersicht; mindestens `spirit_count`). Beispiel: 8.
@export var max_spirits: int = 8
## Nach so vielen Millisekunden erlischt ein Geist (größer als 0). Beispiel: 12000.
@export var lifetime_ms: float = 12000.0
## So viele Millisekunden nach dem Erlöschen bildet sich ein Geist neu (ab 0). Beispiel: 3000.
@export var reform_ms: float = 3000.0

@export_group("Boss-Kampf")
## Umkreis um die Figur, in dem die Geister im Boss-Kampf Boss und Diener von selbst angreifen
## (größer als 0); unabhängig vom Umkreis im Dungeon. Beispiel: 600.
@export var arena_range_px: float = 600.0
## Zuschlag in Prozent, wenn die Geister auf Befehl (`fire` gehalten) das Ziel am Mauszeiger
## angreifen (ab 0). Beispiel: 25.
@export var command_damage_bonus_percent: float = 25.0
## So weit darf der Mauszeiger neben dem Rand eines Ziels liegen, damit es das Ziel des Befehls ist
## (ab 0). Beispiel: 60.
@export var command_pick_radius_px: float = 60.0

@export_group("Optik")
## Wie die Geister aussehen: Flammengestalten, Anlauf und Sturz, Erlöschen, Neubildung
## (`EmberSpiritsLook`, nur Bild, Regel 8).
@export var look: EmberSpiritsLook = null


## Prüft sich selbst (Regel 8) samt der Grundwerte. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := super.validate()
	for positive_name: String in ["lifetime_ms", "arena_range_px"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"reform_ms", "command_damage_bonus_percent", "command_pick_radius_px"
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	if spirit_count < 1:
		problems.append("spirit_count muss mindestens 1 sein.")
	if max_spirits < spirit_count:
		problems.append("max_spirits muss mindestens spirit_count sein.")
	if look != null:
		for look_problem in look.validate():
			problems.append("look: %s" % look_problem)
	if traits != null and traits.tags & AbilityTag.Tag.COMPANION == 0:
		problems.append("traits.tags braucht das Tag Begleiter.")
	return problems
