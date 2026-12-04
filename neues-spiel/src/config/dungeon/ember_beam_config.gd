class_name EmberBeamConfig
extends AbilityDef
## Der Glutstrahl (PRD Zauber, Auslöser, Runenwörter 4.2), ein Start-Zauber der gleichnamigen
## Fertigkeits-Rune: ein Dauerstrahl, der sein Ziel im Takt trifft und sich auf demselben Ziel
## aufheizt. Die Grundwerte stehen in `AbilityDef`: `base_damage_factor` ist der Schaden EINES
## Takts als Vielfaches des Basiswerts von `attack_damage`, `base_cooldown_ms` ist der Takt (die
## Abklingzeitverringerung und die Runen-Preise auf die Abklingzeit verkürzen bzw. verlängern ihn),
## `base_range_px` die Reichweite im Dungeon; `projectile_speed_px` liest der Strahl nicht (0).
## Schaden, Krit (je Takt ein eigener Wurf), Lebensraub und Abklingzeit-Verringerung kommen aus den
## Endwerten (Regel 9).
##
## Im Dungeon haftet er am nächsten Gegner in Reichweite, im Boss-Kampf geht er zur Maus, solange
## `fire` gehalten wird, und trifft das erste Ziel. Ein Wurf ist jede volle Sekunde des Strahls
## (Aderlass, „jeder n-te Wurf“), ein Treffer jeder Takt. Der Strahl verlässt die Arena nie. Die
## Akzentfarbe (Regel 14) trägt die Fertigkeits-Rune (`SkillRuneDef`).

@export_group("Aufheizen")
## Je so viele Millisekunden auf demselben Ziel steigt der Schaden um eine Stufe (größer als 0).
## Ein neues Ziel beginnt bei 0, im Boss-Kampf auch das Loslassen. Beispiel: 500.
@export var heat_step_ms: float = 500.0
## Zuschlag auf den Schaden je Stufe des Aufheizens in Prozent (größer als 0). Beispiel: 10.
@export var heat_step_percent: float = 10.0
## Höchster Zuschlag des Aufheizens in Prozent (mindestens `heat_step_percent`). Beispiel: 100.
@export var heat_max_percent: float = 100.0

@export_group("Preis")
## So viel Prozent langsamer läuft die Figur, solange der Strahl brennt (0 bis unter 100).
## Beispiel: 20.
@export var move_slow_percent: float = 20.0

@export_group("Boss-Kampf")
## Länge des Strahls von der Stabspitze zur Maus im Boss-Kampf in Einheiten (größer als 0); er
## trifft das erste Ziel auf dieser Strecke. Unabhängig von der Reichweite im Dungeon.
@export var arena_range_px: float = 600.0
## Breite der Linie, auf der der Strahl im Boss-Kampf sein erstes Ziel sucht, in Einheiten (ab 0;
## Trefferkreis plus halbe Breite). Beispiel: 24.
@export var aim_width_px: float = 24.0

@export_group("Optik (vorläufig)")
## Breite des gezeichneten Strahls in Einheiten (größer als 0); unabhängig von `aim_width_px`.
@export var beam_width_px: float = 6.0
## Farbe des Strahls ohne Aufheizen.
@export var beam_color: Color = Color(1.0, 0.55, 0.15, 0.9)
## Farbe des Strahls bei vollem Aufheizen (dazwischen gemischt).
@export var hot_beam_color: Color = Color(1.0, 0.97, 0.85, 1.0)
## Faktor auf die Breite eines Nebenstrahls der Rune Streulicht (größer als 0, höchstens 1).
@export var split_width_factor: float = 0.5


## Der Faktor auf das Tempo der Figur, solange der Strahl brennt (0,8 = 20 % langsamer).
func get_move_speed_factor() -> float:
	return 1.0 - move_slow_percent / 100.0


## Prüft sich selbst (Regel 8) samt der Grundwerte. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := super.validate()
	for positive_name: String in [
		"heat_step_ms", "heat_step_percent", "arena_range_px", "beam_width_px", "split_width_factor"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	if heat_max_percent < heat_step_percent:
		problems.append("heat_max_percent muss mindestens heat_step_percent sein.")
	if move_slow_percent < 0.0 or move_slow_percent >= 100.0:
		problems.append("move_slow_percent muss von 0 bis unter 100 liegen.")
	if aim_width_px < 0.0:
		problems.append("aim_width_px darf nicht negativ sein.")
	if split_width_factor > 1.0:
		problems.append("split_width_factor darf höchstens 1 sein.")
	if traits != null and traits.tags & AbilityTag.Tag.CHANNEL == 0:
		problems.append("traits.tags braucht das Tag Kanal.")
	return problems
