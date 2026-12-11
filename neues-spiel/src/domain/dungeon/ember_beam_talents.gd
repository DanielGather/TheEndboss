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
## - Formen des vierten Rangs (`form`): Prisma (Nebenstrahlen mit eigener Hitze), Schweißbrenner
##   (kurzer Kegel, schnelleres Aufheizen) und Leuchtfeuer (kreist um die Figur, `EmberBeamBeacon`),
##   mit Vertiefungen (Brechung, Vorgewärmt, Gegenlicht) und Meisterkarten (Spektrum, Plasmaflamme,
##   Feuermühle).
## - Hitzeschild, Kühler Kopf, Funkenschritt, Wärmequelle (nur am Hauptzauber) und Funkenhitze.

## Die Form des vierten Rangs (eine Wahl; ohne Talent `NONE`).
enum Form { NONE, PRISM, WELDING_TORCH, BEACON }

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

## Die Form des vierten Rangs.
var form: Form = Form.NONE
## Prisma: so viele Nebenstrahlen (Brechung: mehr, es gilt die größere Zahl), ihr Schaden in
## Prozent eines Takts (Spektrum Stufe 2: mehr) und höchstens so viele Nebenstrahlen zusammen mit
## denen der Rune Streulicht.
var prism_count: int = 0
var prism_damage_percent: float = 0.0
var prism_max_beams: int = 0
## Spektrum: Die Nebenstrahlen des Prismas tragen die Elemente, die der Strahl nicht hat.
var has_spectrum: bool = false
## Schweißbrenner: Reichweite in Prozent, Öffnung des Kegels in Grad, Faktor auf das Aufheizen und
## höchstens so viele Gegner je Takt (mit dem Ziel).
var torch_range_percent: float = 100.0
var torch_cone_deg: float = 0.0
var torch_heat_factor: float = 1.0
var torch_max_targets: int = 0
## Vorgewärmt: Wechselt der Brenner auf einen Gegner, der schon im Kegel war, behält er so viel
## Prozent der Hitze (0 = ohne; er wählt dann zuerst einen solchen Gegner).
var cone_keep_percent: float = 0.0
## Plasmaflamme: höchste Hitze des Brenners in Prozent (0 = die der Config); Stufe 2: ohne
## Verlangsamung der Figur.
var plasma_max_percent: float = 0.0
var plasma_without_slow: bool = false
## Leuchtfeuer: eine Runde in so vielen Millisekunden (vor der Abklingzeitverringerung), Schaden in
## Takten ohne Hitze, so viele Strahlen (Gegenlicht: zwei, gegenüber).
var beacon_round_ms: float = 0.0
var beacon_tick_count: int = 0
var beacon_beams: int = 0
## Feuermühle: so weit stößt ein Überstrichener in Drehrichtung (0 = gar nicht); Stufe 2: eine Runde
## in so vielen Millisekunden (0 = wie Leuchtfeuer; es gilt die kürzere).
var mill_push_px: float = 0.0
var mill_round_ms: float = 0.0
## Hitzeschild: so viel Prozent weniger Schaden an der Figur bei voller Hitze (0 = ohne).
var shield_percent: float = 0.0
## Kühler Kopf: so viel Prozent langsamer beim Strahlen statt der Config (0 = die der Config).
var cool_slow_percent: float = 0.0
## Funkenhitze: höchstens so viele Stufen je Sekunde aus kritischen Takten am Ziel (0 = ohne).
var spark_heat_per_s: int = 0
## Funkenschritt: Nach einem Blink beginnt der Strahl am nächsten Ziel mit voller Hitze.
var heats_after_blink: bool = false
## Wärmequelle: Heilung in Prozent des Lebens je voller Sekunde auf demselben Ziel und bei voller
## Hitze (0 = ohne).
var heal_percent: float = 0.0
## Hitzeschub (Mechanik-Karte, PRD Karten 7): je `buildup_step_ms` am selben Ziel so viel Prozent
## mehr Schaden, höchstens `buildup_max_percent`.
var buildup_percent: float = 0.0
var buildup_step_ms: float = 0.0
var buildup_max_percent: float = 0.0
## Strahlteilung (Mechanik-Karte): Stirbt das Ziel, trifft der Strahl `split_on_death_ms` lang so
## viele weitere Gegner mit `split_on_death_percent` %.
var split_on_death_beams: int = 0
var split_on_death_ms: float = 0.0
var split_on_death_percent: float = 0.0
var full_heat_heal_percent: float = 0.0


## Faktor auf die Reichweite des Strahls (Fernglut, Schweißbrenner), 1 = unverändert.
func get_range_factor() -> float:
	var factor := 1.0 + range_bonus_percent / 100.0
	if form == Form.WELDING_TORCH:
		factor *= torch_range_percent / 100.0
	return factor


## Faktor auf das Tempo des Aufheizens (Schweißbrenner), 1 = unverändert.
func get_heat_rate_factor() -> float:
	return torch_heat_factor if form == Form.WELDING_TORCH else 1.0


## Die höchste Hitze in Prozent (Plasmaflamme nur mit dem Schweißbrenner); 0 = die der Config.
func get_max_heat_percent() -> float:
	return plasma_max_percent if form == Form.WELDING_TORCH else 0.0


## Wie viele Nebenstrahlen der Strahl hat, mit `split_count` der Rune Streulicht: mit Prisma
## dessen eigene zuerst, zusammen höchstens die Grenze; ohne Prisma die der Rune.
func get_side_beam_count(split_count: int) -> int:
	if form != Form.PRISM:
		return split_count
	return mini(prism_count + split_count, prism_max_beams)


## Eine Runde des Leuchtfeuers in Millisekunden: die kürzere aus Leuchtfeuer und Feuermühle, mit
## dem Verhältnis von `tick_ms` zum Takt der Config (`base_tick_ms`) wie der Takt verkürzt.
func get_round_ms(tick_ms: float, base_tick_ms: float) -> float:
	var round_ms := beacon_round_ms
	if mill_round_ms > 0.0:
		round_ms = minf(round_ms, mill_round_ms)
	return round_ms * tick_ms / base_tick_ms


## So viel Prozent langsamer läuft die Figur beim Strahlen (`config_percent` aus der Config):
## Leuchtfeuer und Plasmaflamme Stufe 2 am Brenner gar nicht, Kühler Kopf weniger.
func get_move_slow_percent(config_percent: float) -> float:
	if form == Form.BEACON or form == Form.WELDING_TORCH and plasma_without_slow:
		return 0.0
	if cool_slow_percent > 0.0:
		return minf(config_percent, cool_slow_percent)
	return config_percent


## Faktor auf den Abstand der Takte: im Stand (Verankert) kürzer, sonst 1.
func get_tick_factor(is_standing: bool) -> float:
	if not is_standing or anchor_speed_percent <= 0.0:
		return 1.0
	return 1.0 / (1.0 + anchor_speed_percent / 100.0)
