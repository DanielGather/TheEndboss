class_name ChainLightningConfig
extends AbilityDef
## Der Kettenblitz (PRD Kettenblitz/Pulsschlag 5.1), ein Start-Zauber der gleichnamigen
## Fertigkeits-Rune. Die Grundwerte stehen in `AbilityDef` (Schaden des ersten Treffers als
## Vielfaches des Basiswerts von `attack_damage`, Abklingzeit, Reichweite im Dungeon;
## `projectile_speed_px` 0 = sofort, kein Flug); dazu kommen die Sprünge und die Werte des
## Boss-Kampfs. Schaden, Krit, Lebensraub und Abklingzeit-Verringerung kommen aus den Endwerten
## (Regel 9).
##
## Im Dungeon trifft er von selbst den nächsten Gegner in Reichweite und springt weiter; im
## Boss-Kampf trifft er den ersten Gegner auf der Linie zur Maus und schlägt ohne Sprungziel erneut
## im selben Ziel ein. Die Akzentfarbe (Regel 14) trägt die Fertigkeits-Rune (`SkillRuneDef`).

@export_group("Kette")
## Wie viele weitere Gegner der Blitz nach dem ersten Treffer trifft (Sprünge, mindestens 0).
@export var jump_count: int = 3
## Umkreis um den zuletzt getroffenen Gegner, in dem der Blitz das nächste noch nicht getroffene
## Ziel sucht, in Einheiten (gemessen von Rand zu Rand der Trefferkreise, größer als 0).
@export var jump_radius_px: float = 200.0
## Schaden jedes Sprungs in Prozent des vorigen Treffers (vor Krit), größer als 0. Beispiel: 75 =
## jeder Sprung macht drei Viertel des vorigen.
@export var jump_damage_percent: float = 75.0

@export_group("Boss-Kampf")
## Breite der Linie von der Stabspitze zum Mauszeiger, auf der der Blitz sein erstes Ziel sucht, in
## Arena-Einheiten (größer als 0).
@export var aim_width_px: float = 24.0
## Wie weit der Blitz im Boss-Kampf reicht, in Arena-Einheiten (größer als 0). Bewusst getrennt von
## `base_range_px` des Dungeons: Die Arena ist ein fester Raum, in dem man selbst zielt.
@export var arena_range_px: float = 1200.0
## Schaden eines erneuten Einschlags im selben Ziel (kein neues Sprungziel) in Prozent des ersten
## Treffers (vor Krit), größer als 0.
@export var repeat_damage_percent: float = 30.0

@export_group("Optik")
## Wie der Blitz aussieht (Kern, Halo, Zacken, Funken, Nachleuchten, Licht); leer = unsichtbar.
@export var look: ChainLightningLook = null


## Prüft sich selbst (Regel 8) samt der Grundwerte. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := super.validate()
	if jump_count < 0:
		problems.append("jump_count darf nicht negativ sein (ist %d)." % jump_count)
	problems.append_array(ConfigChecks.find_positive_problems("jump_radius_px", jump_radius_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("jump_damage_percent", jump_damage_percent)
	)
	problems.append_array(ConfigChecks.find_positive_problems("aim_width_px", aim_width_px))
	problems.append_array(ConfigChecks.find_positive_problems("arena_range_px", arena_range_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("repeat_damage_percent", repeat_damage_percent)
	)
	if look != null:
		for look_problem in look.validate():
			problems.append("look: %s" % look_problem)
	if traits != null and traits.tags & AbilityTag.Tag.CHAIN == 0:
		problems.append("traits.tags braucht das Tag Kette.")
	return problems
