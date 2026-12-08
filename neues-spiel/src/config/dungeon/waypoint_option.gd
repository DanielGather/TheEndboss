class_name WaypointOption
extends AbilityUpgradeOption
## Eine Option einer Wegmarke (PRD Karten, Builds und Entwicklungen 10): ein Pfad, ein
## Schlüsselstein, ein Pakt oder die Füll-Option Vielseitigkeit. Sie ist eine Karte mit eigener
## Seltenheit (`WAYPOINT`): Ihr Effekt geht wie jede Karte in die Summe (`RunUpgradeState`), aber
## sie steht nie im Kartenpool (`DungeonAbilitiesConfig.upgrades`), sondern in der `WaypointConfig`.
## Gezogen wird sie nur von der Wegmarke (`WaypointRoller`).

## Welche Art von Wegmarke die Option anbietet. Die `.tres` speichern die Werte als Zahl: Neue
## kommen nur ans Ende.
enum Kind {
	## Level 10: Dauerbonus, verdoppelt die Resonanz seiner Tags, schmälert den Kartenpool.
	PATH,
	## Level 20: eine Regel, die den Build umbaut.
	KEYSTONE,
	## Ab Level 30: ein Handel, jeder höchstens einmal je Lauf.
	PACT,
	## Füllt auf, wenn weniger Optionen passen als Plätze da sind (Vielseitigkeit).
	FILLER,
}

## Was nach der Wahl noch zu entscheiden oder zu tun ist. Die `.tres` speichern die Werte als Zahl:
## Neue kommen nur ans Ende.
enum FollowUp {
	## Nichts: Der Effekt wirkt wie eine Karte.
	NONE,
	## Opfer: eine gewählte Karte aufgeben, eine andere auf ihre legendäre Seltenheit heben.
	SACRIFICE,
	## Erzwungene Verschmelzung: eine Verschmelzung zweier Zusatz-Fähigkeiten ohne Stufe 5.
	FORCED_FUSION,
	## Zauberbund: einen zweiten Start-Zauber aus den Fertigkeits-Runen wählen.
	SPELL_BOND,
	## Krönung: die Meisterkarte der gewählten Talent-Form auf Stufe 2.
	CROWNING,
}

@export_group("Wegmarke")
## Art der Wegmarke.
@export var waypoint_kind: Kind = Kind.PATH
## Der Meilenstein, der die Option freischaltet; leer = von Anfang an frei.
@export var unlock: UnlockConditionDef
## Nur bei Pfaden: die Tags des Pfads (`AbilityTag`). Ihre Resonanz zählt doppelt, und der
## Kartenpool verliert Karten, die keines davon und kein Element des Builds tragen.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var path_tags: int = 0
## Was nach der Wahl noch zu entscheiden oder zu tun ist.
@export var follow_up: FollowUp = FollowUp.NONE
## Braucht die Option die Krit-Regel für sich (Kritischer Fokus)? Dann wird sie nicht angeboten,
## wenn eine Rune im Stab schon eine eigene hat (Daniel, 08.12.2026).
@export var needs_free_crit_rule: bool = false
## Akzentfarbe der Option im Wegmarken-Fenster (Regel 14).
@export var accent_color: Color = Color(0.85, 0.7, 0.35)


## Ist die Option für den Spieler freigeschaltet? `spell_kills`: Kills je Zauber (Quellen-ID).
func is_unlocked(stats: MilestoneStats, spell_kills: Dictionary[String, int]) -> bool:
	return unlock == null or unlock.is_met(stats, spell_kills)


func validate() -> Array[String]:
	var problems := super.validate()
	if rarity != UpgradeRarity.Rarity.WAYPOINT:
		problems.append("Eine Wegmarken-Option hat die Seltenheit Wegmarke.")
	if waypoint_kind == Kind.PATH and path_tags == 0:
		problems.append("Ein Pfad braucht path_tags.")
	if waypoint_kind != Kind.PATH and path_tags != 0:
		problems.append("path_tags gilt nur für Pfade.")
	if unlock != null:
		for unlock_problem in unlock.validate():
			problems.append("unlock: %s" % unlock_problem)
	return problems
