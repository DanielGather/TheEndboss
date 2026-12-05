class_name RuneMineTalents
extends RefCounted
## Die Sonderverhalten der Runenminen-Talente (PRD Talentbäume der Zauber 7.4, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.mine_talents`) und mit den Werten an die
## Runenmine gegeben (`EffectiveAbilityStats.mine_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus). Der `RuneMineStartSpell` wertet sie aus,
## nachwirkende Explosionen und Treffer ohne Schaden baut `RuneMineBlasts`.
##
## - Stolperdraht: größerer Kontaktkreis. Hohlladung: Wer die Mine berührt, nimmt mehr.
## - Minenwurf: Die Mine landet zum nächsten Gegner hin. Lockrune: Scharfe Minen locken Gegner an.
## - Nachbeben, Nachschub (nur am Hauptzauber), Fesselrune.
## - Formen des vierten Rangs (`form`): Springmine (springt Gegner an), Glyphenkreis (Ring aus
##   kleinen Minen, nur am Hauptzauber) und Zeitbombe (zündet nach einer Zeit), mit Vertiefungen
##   (Doppelsprung, Runenzirkel, Pechfalle) und Meisterkarten (Bombardement, Glyphenbann,
##   Zweitzündung).
## - Fernzünder; Minenläufer, Dichtes Feld, Letzte Reserve, Eingegraben (nur am Hauptzauber).

## Die Form des vierten Rangs (eine Wahl; ohne Talent `NONE`).
enum Form { NONE, LEAPING, GLYPH_RING, TIME_BOMB }

## Stolperdraht: Zuschlag auf den Kontaktkreis in Prozent, additiv.
var trigger_bonus_percent: float = 0.0
## Hohlladung: So viel Prozent des Schadens nimmt der Gegner, der die Mine durch Berührung zündet
## (0 = ohne).
var toucher_damage_percent: float = 0.0
## Minenwurf: So weit landet die Mine zum nächsten Gegner hin (0 = unter der Figur).
var throw_range_px: float = 0.0
## Lockrune: Gegner in diesem Umkreis um eine scharfe Mine laufen auf sie zu, und so lange folgen
## sie ihr noch (0 = ohne).
var lure_radius_px: float = 0.0
var lure_memory_ms: float = 0.0
## Nachbeben: so lange nach der Explosion, im so viel Mal größeren Umkreis, mit so viel Prozent
## (0 = ohne).
var aftershock_delay_ms: float = 0.0
var aftershock_radius_factor: float = 1.0
var aftershock_damage_percent: float = 0.0
## Nachschub: Nach einer Zündung durch Berührung ist die Abklingzeit um, höchstens einmal je so
## vielen Millisekunden (0 = ohne).
var resupply_lockout_ms: float = 0.0
## Fesselrune: So lange stehen Gegner nach der Explosion still, Elite so lange (0 = ohne).
var bind_hold_ms: float = 0.0
var bind_elite_hold_ms: float = 0.0

## Die Form des vierten Rangs.
var form: Form = Form.NONE
## Springmine: Umkreis der Suche und Tempo des Sprungs.
var leap_radius_px: float = 0.0
var leap_speed_px: float = 0.0
## Glyphenkreis: jedes so vielte Legen (Runenzirkel: öfter, es gilt die kleinere Zahl) legt so viele
## kleine Minen im Abstand um die Mine, mit so viel Prozent Schaden (Glyphenbann Stufe 2: mehr), so
## großem Umkreis und höchstens so vielen zugleich.
var ring_every_nth: int = 0
var ring_count: int = 0
var ring_distance_px: float = 0.0
var ring_damage_percent: float = 0.0
var ring_radius_px: float = 0.0
var ring_max_mines: int = 0
## Zeitbombe: zündet so lange nach dem Legen, mit so viel Prozent Schaden.
var bomb_fuse_ms: float = 0.0
var bomb_damage_percent: float = 100.0
## Doppelsprung: Nach der Explosion springt die Mine zum nächsten Gegner in diesem Umkreis und
## explodiert dort mit so viel Prozent (0 = ohne).
var double_leap_radius_px: float = 0.0
var double_leap_damage_percent: float = 0.0
## Pechfalle: Gegner im Umkreis einer tickenden Zeitbombe sind so viel Prozent langsamer, so lange
## nach dem Verlassen (0 = ohne).
var tar_slow_percent: float = 0.0
var tar_memory_ms: float = 0.0
## Bombardement: Eine Springmine teilt sich beim Sprung in zwei mit je so viel Prozent (0 = ohne).
var split_damage_percent: float = 0.0
## Glyphenbann: Gegner im Inneren eines ganzen Rings stehen still, höchstens so lange nach dem Legen
## des Rings, und so lange nach jedem Bild (0 = ohne).
var ban_max_ms: float = 0.0
var ban_step_ms: float = 0.0
## Zweitzündung: Eine explodierte Zeitbombe legt einmal eine neue mit so viel Prozent (0 = ohne).
var rebirth_damage_percent: float = 0.0
## Fernzünder: Eine scharfe Mine, die so lange unberührt liegt, zündet, sobald ein Gegner im so viel
## Mal größeren Umkreis ist, und trifft dann so weit (0 = ohne; mit der Zeitbombe ohne Wirkung).
var remote_idle_ms: float = 0.0
var remote_radius_factor: float = 1.0
## Minenläufer: Über eine eigene Mine gelaufen, ist die Figur so lange so viel Prozent schneller
## (0 = ohne).
var runner_speed_percent: float = 0.0
var runner_duration_ms: float = 0.0
## Dichtes Feld: so viele Minen mehr gleichzeitig.
var extra_mines: int = 0
## Letzte Reserve: Unter so viel Prozent Leben ist jede neue Mine sofort scharf und macht so viel
## Prozent mehr (0 = ohne).
var reserve_life_percent: float = 0.0
var reserve_damage_percent: float = 0.0
## Eingegraben: Seit so vielen Millisekunden nicht bewegt, legt die Figur so viel Prozent schneller
## (0 = ohne).
var dig_in_standing_ms: float = 0.0
var dig_in_speed_percent: float = 0.0


## Faktor auf den Kontaktkreis (Stolperdraht), 1 = unverändert.
func get_trigger_factor() -> float:
	return 1.0 + trigger_bonus_percent / 100.0


## Faktor auf den Schaden einer neuen Mine: Zeitbombe, Letzte Reserve (nur `is_reserve`).
func get_lay_damage_factor(is_reserve: bool) -> float:
	var factor := bomb_damage_percent / 100.0 if form == Form.TIME_BOMB else 1.0
	if is_reserve:
		factor *= 1.0 + reserve_damage_percent / 100.0
	return factor


## Ist die Letzte Reserve bei diesem Anteil am Leben aktiv?
func is_reserve_active(hp_fraction: float) -> bool:
	return reserve_life_percent > 0.0 and hp_fraction * 100.0 < reserve_life_percent


## Wird mit diesem Legen (dem `lay_count`-ten des Hauptzaubers) ein Ring gelegt (Glyphenkreis)?
func lays_ring(lay_count: int) -> bool:
	return form == Form.GLYPH_RING and ring_every_nth > 0 and lay_count % ring_every_nth == 0


## Faktor auf die Abklingzeit des Legens (Eingegraben im Stand), 1 = unverändert.
func get_cooldown_factor(standing_ms: float) -> float:
	if dig_in_standing_ms <= 0.0 or standing_ms < dig_in_standing_ms:
		return 1.0
	return 1.0 / (1.0 + dig_in_speed_percent / 100.0)
