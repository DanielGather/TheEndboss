class_name FrostLanceConfig
extends AbilityDef
## Die Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1), ein Start-Zauber der gleichnamigen
## Fertigkeits-Rune: ein langsames, schweres Frost-Geschoss mit Durchschlag. Die Grundwerte
## stehen in `AbilityDef` (Schaden als Vielfaches des Basiswerts von `attack_damage`,
## Abklingzeit, Reichweite der Zielsuche im Dungeon, Fluggeschwindigkeit; dieselben im
## Boss-Kampf); dazu kommen Durchschlag, Kälte und Zersplittern. Schaden, Krit, Lebensraub und
## Abklingzeit-Verringerung kommen aus den Endwerten (Regel 9).
##
## Sie fliegt mit den Geschossen des Feuerballs (Dungeon `DungeonFireballShots`, Boss-Kampf
## `BossFireballVolley`), also passen alle Projektil-Runen; verlässt sie die Arena, ohne zu treffen,
## heilt sie Warlock und Deathknight wie ein Feuerball. Die Akzentfarbe (Regel 14) trägt die
## Fertigkeits-Rune (`SkillRuneDef`).

@export_group("Durchschlag")
## So viele Gegner durchschlägt die Lanze, bevor sie am nächsten endet (mindestens 0); 2 = sie
## trifft bis zu drei Gegner. Durchbohren-Runen kommen dazu.
@export var pierce_count: int = 2

@export_group("Kälte")
## Faktor auf die Kälte jedes Treffers der Lanze gegenüber einem gewöhnlichen Frost-Treffer (im
## Boss-Kampf auf die Füllung der Frostleiste), größer als 0. 2 = doppelt so viel.
@export var chill_factor: float = 2.0

@export_group("Zersplittern")
## Trifft die Lanze direkt einen eingefrorenen Gegner (im Boss-Kampf einen spröden Boss), geht
## dieser Anteil des Treffers in Prozent als Frostschaden an alle Ziele im Umkreis (größer als 0).
@export var shatter_damage_percent: float = 60.0
## Umkreis des Zersplitterns um das getroffene Ziel in Einheiten (größer als 0); der Trefferkreis
## der Ziele zählt mit.
@export var shatter_radius_px: float = 120.0

@export_group("Optik")
## Wie die Lanze aussieht: Eiskristall, Nebelschleppe, Zersplittern als Scherbenwolke
## (`FrostLanceLook`, nur Bild, Regel 8).
@export var look: FrostLanceLook = null


## Prüft sich selbst (Regel 8) samt der Grundwerte. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := super.validate()
	if pierce_count < 0:
		problems.append("pierce_count darf nicht negativ sein (ist %d)." % pierce_count)
	problems.append_array(ConfigChecks.find_positive_problems("chill_factor", chill_factor))
	problems.append_array(
		ConfigChecks.find_positive_problems("shatter_damage_percent", shatter_damage_percent)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("shatter_radius_px", shatter_radius_px)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("projectile_speed_px", projectile_speed_px)
	)
	if look != null:
		for look_problem in look.validate():
			problems.append("look: %s" % look_problem)
	if traits != null and traits.tags & AbilityTag.Tag.PROJECTILE == 0:
		problems.append("traits.tags braucht das Tag Projektil.")
	if traits != null and traits.tags & AbilityTag.Tag.FROST == 0:
		problems.append("traits.tags braucht das Tag Frost.")
	return problems
