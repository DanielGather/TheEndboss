class_name PulseConfig
extends AbilityDef
## Der Pulsschlag (PRD Kettenblitz/Pulsschlag 5.2), ein Start-Zauber der gleichnamigen
## Fertigkeits-Rune: ein Puls um die Figur, der jeden Gegner im Kreis trifft, in der Mitte mit dem
## vollen Schaden, zum Rand hin linear weniger. Die Grundwerte stehen in `AbilityDef` (Schaden in
## der Mitte als Vielfaches des Basiswerts von `attack_damage`, Abklingzeit;
## `projectile_speed_px` 0 = sofort, kein Flug). `base_range_px` liest der Pulsschlag nicht: Er
## pulst, sobald ein Gegner in seinem Radius ist. Schaden, Krit, Lebensraub und
## Abklingzeit-Verringerung kommen aus den Endwerten (Regel 9), der Radius wächst mit dem
## Wirkungsbereich und den Flächen-Zuschlägen.
##
## Im Dungeon pulst er von selbst, im Boss-Kampf, solange `fire` gehalten wird. Ein Puls würfelt den
## Krit einmal; alle seine Treffer tragen das Krit-Flag. Die Akzentfarbe (Regel 14) trägt die
## Fertigkeits-Rune (`SkillRuneDef`).

@export_group("Fläche")
## Radius des Kreises um die Figur in Einheiten, vor Wirkungsbereich und Flächen-Zuschlägen
## (größer als 0). Gilt im Dungeon und im Boss-Kampf; getroffen wird, wessen Trefferkreis
## hineinragt. Beispiel: 150.
@export var base_radius_px: float = 150.0
## Schaden am Rand des Kreises in Prozent des Schadens in der Mitte (größer als 0, höchstens 100);
## dazwischen linear. Gemessen wird vom nächsten Punkt des Ziels aus: Wer die Figur berührt, nimmt
## den vollen Schaden. Beispiel: 50.
@export var edge_damage_percent: float = 50.0

@export_group("Optik")
## Wie der Puls aussieht (Druckwelle, Kern, Glut, Brandspur, Licht); leer = unsichtbar.
@export var look: PulseLook = null


## Prüft sich selbst (Regel 8) samt der Grundwerte. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := super.validate()
	problems.append_array(ConfigChecks.find_positive_problems("base_radius_px", base_radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("edge_damage_percent", edge_damage_percent)
	)
	if edge_damage_percent > 100.0:
		problems.append(
			"edge_damage_percent darf höchstens 100 sein (ist %s)." % edge_damage_percent
		)
	if look != null:
		for look_problem in look.validate():
			problems.append("look: %s" % look_problem)
	if traits != null and traits.tags & AbilityTag.Tag.AREA == 0:
		problems.append("traits.tags braucht das Tag Fläche.")
	return problems
