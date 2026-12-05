class_name EmberBeamTalents
extends RefCounted
## Die Sonderverhalten der Glutstrahl-Talente (PRD Talentbäume der Zauber 7.2, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.beam_talents`) und mit den Werten an
## den Glutstrahl gegeben (`EffectiveAbilityStats.beam_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus). Der `EmberBeamStartSpell` wertet sie
## aus, die Hitze zählt der `EmberBeamChannel`.
##
## - Fernglut: Der Strahl reicht weiter (mit Bündelung multipliziert).
## - Überhitzen: Bei voller Hitze steigt sie langsamer weiter, bis zu einer eigenen Grenze.
## - Übersprung: Ein neues Ziel behält einen Teil der Hitze.
## - Verankert und Festbrennen (nur am Hauptzauber): Im Stand kommt der Takt schneller, und das
##   Ziel ist langsamer, solange der Strahl es trifft.
## - Glutausbruch: Volle Hitze bricht einmal je Ziel im Umkreis aus.
## - Streifglut: Gegner auf der Linie zwischen Figur und Ziel nehmen Nebentakte.

## Fernglut: Zuschlag auf die Reichweite in Prozent, additiv.
var range_bonus_percent: float = 0.0
## Überhitzen: so viel Prozent steigt die Hitze über die volle Hitze hinaus (0 = ohne), eine Stufe
## je so vielen Millisekunden (statt `EmberBeamConfig.heat_step_ms`).
var overheat_percent: float = 0.0
var overheat_step_ms: float = 0.0
## Übersprung: so viel Prozent seiner Hitze behält der Strahl auf einem neuen Ziel.
var switch_keep_percent: float = 0.0
## Verankert und Festbrennen: Seit so vielen Millisekunden nicht bewegt gilt die Figur als im Stand
## (0 = ohne beide).
var standing_ms: float = 0.0
## Verankert: So viel Prozent schneller kommt der Takt im Stand (0 = ohne).
var anchor_speed_percent: float = 0.0
## Glutausbruch: Umkreis um das Ziel (0 = ohne) und Schaden in Takten mit Hitze.
var outburst_radius_px: float = 0.0
var outburst_tick_count: int = 0
## Streifglut: Breite der Linie (0 = ohne), Schaden je Takt in Prozent eines Takts ohne Hitze und
## höchstens so viele Gegner je Takt.
var graze_width_px: float = 0.0
var graze_damage_percent: float = 0.0
var graze_max_targets: int = 0
## Festbrennen: So viel Prozent langsamer ist das Ziel im Stand (0 = ohne), so lange nach jedem
## Takt.
var burn_in_slow_percent: float = 0.0
var burn_in_slow_ms: float = 0.0


## Faktor auf die Reichweite des Strahls (Fernglut), 1 = unverändert.
func get_range_factor() -> float:
	return 1.0 + range_bonus_percent / 100.0


## Faktor auf den Abstand der Takte: im Stand (Verankert) kürzer, sonst 1.
func get_tick_factor(is_standing: bool) -> float:
	if not is_standing or anchor_speed_percent <= 0.0:
		return 1.0
	return 1.0 / (1.0 + anchor_speed_percent / 100.0)
