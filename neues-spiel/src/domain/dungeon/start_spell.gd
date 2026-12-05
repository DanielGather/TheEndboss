@abstract class_name StartSpell
extends RefCounted
## Der Start-Zauber der Spielfigur im Dungeon als Entscheidung (PRD Kettenblitz/Pulsschlag 4.1):
## was der `DungeonSpellcaster` von jedem Zauber wissen muss. Wann gewirkt wird, entscheidet für
## jeden Zauber derselbe Takt (`FireballAutoCast`: der nächste Gegner in Reichweite, die
## Abklingzeit und der Schussrhythmus `CastPattern`, also auch die Stabeigenschaft Salve). Je Zauber
## eine Unterklasse; der Feuerball (`FireballStartSpell`) ist die erste. Werte und Zeit kommen als
## Parameter (Regel 5). Zustand eines Laufs.
##
## Ein Wurf hat zwei Schritte: `plan_cast` entscheidet und startet die Abklingzeit, die Figur gibt
## ihn frei, wenn ihre Cast-Animation so weit ist (`DungeonSpellcaster.launch_volley`).

## Zielwahl, Abklingzeit und Schussrhythmus, gleich für jeden Start-Zauber.
var auto_cast: FireballAutoCast = FireballAutoCast.new()

## Welche Fähigkeit des Dungeons der Zauber ist (Karten, Upgrades, Dev-Schalter).
@abstract func get_ability_id() -> DungeonAbility.Id

## Wem seine Treffer und Kills gehören (`AbilityHit.source_ability_id`, Talentbaum, Kunstwerke).
@abstract func get_source_id() -> StringName

## Seine Fähigkeit in den Configs (Grundwerte, Lebensraub-Anteil).
@abstract func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef

## Die Figur ist geblinkt (Schlüsselknoten Blinkfeuer: die nächsten Würfe treffen kritisch).
@abstract func on_blink() -> void

## Was der Zauber mit diesen Werten gerade kann, für die Fähigkeiten-Leiste des Laufs.
@abstract func build_info(stats: EffectiveAbilityStats) -> AbilityInfo


## Die Werte des nächsten Wurfs (`hp_fraction` = Anteil am Leben). Ohne Eigenes unverändert.
func adapt(stats: EffectiveAbilityStats, _hp_fraction: float) -> EffectiveAbilityStats:
	return stats


## Wo die Figur in diesem Bild steht (einmal je Bild; Talent Statik des Kettenblitzes zählt daraus
## die gelaufene Strecke). Ohne Eigenes nichts.
func note_figure_position(_position: Vector2) -> void:
	pass


## Die Abklingzeit (die Anzeige liest sie, Krit-Glut verkürzt sie).
func get_cooldown() -> AbilityCooldown:
	return auto_cast.cooldown


## Ein Schritt (das gedeckelte Delta) von der Figur `origin` aus: Gibt das Ziel des Wurfs zurück,
## der jetzt beginnt (seine Abklingzeit läuft schon), oder `null`.
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	return auto_cast.advance(delta_ms, origin, enemies, stats, while_no_target)
