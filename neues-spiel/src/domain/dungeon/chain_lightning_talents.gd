class_name ChainLightningTalents
extends RefCounted
## Die Sonderverhalten der Kettenblitz-Talente (PRD Talentbäume der Zauber 5, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.chain_talents`) und mit den Werten an
## den Kettenblitz gegeben (`EffectiveAbilityStats.chain_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus).
##
## - Weitsprung: größerer Sprung-Umkreis (`ChainShape.get_jump_radius`).
## - Leitfähig: Ein Sprung auf einen geschockten Gegner verliert keinen Schaden
##   (`ChainShape.get_jump_factor_onto`).
## - Erdung: Der erste Einschlag macht mehr, jeder Sprung verliert mehr (`ChainShape`).
## - Statik: Je gelaufene Strecke mehr Schaden für den nächsten Wurf, mit Obergrenze; Entladung: Mit
##   voller Ladung trifft der erste Einschlag sicher kritisch (`ChainLightningStartSpell`).
## - Rückschlag: Am Ende der Hauptkette springt der Blitz zum ersten Ziel zurück
##   (`ChainLightningPath.add_return_strike`).
## - Nachzucken: Getroffene Gegner nehmen nach einer Zeit noch einmal einen Teil des Treffers
##   (`ChainTwitches`).

## Weitsprung: Zuschlag auf den Sprung-Umkreis in Prozent, additiv.
var jump_radius_bonus_percent: float = 0.0
## Leitfähig: Schaden eines Sprungs auf einen geschockten Gegner in Prozent des vorigen Treffers
## (gilt nur, wenn er höher ist als der normale Sprung); 0 = ohne Leitfähig.
var shocked_jump_percent: float = 0.0
## Erdung: Zuschlag auf den ersten Einschlag in Prozent.
var first_hit_bonus_percent: float = 0.0
## Erdung: so viel Prozent verliert jeder Sprung zusätzlich (Faktor auf den Sprung).
var jump_loss_percent: float = 0.0
## Statik: Strecke je Stufe in Einheiten; 0 = ohne Statik.
var static_step_px: float = 0.0
## Statik: Zuschlag je volle Stufe in Prozent.
var static_percent_per_step: float = 0.0
## Statik: höchster Zuschlag in Prozent (volle Ladung).
var static_max_percent: float = 0.0
## Entladung: Trifft der erste Einschlag mit voller Ladung sicher kritisch?
var discharges: bool = false
## Rückschlag: Schaden des Rücksprungs in Prozent des ersten Einschlags; 0 = ohne Rückschlag.
var return_damage_percent: float = 0.0
## Nachzucken: nach so vielen Millisekunden zuckt ein Getroffener.
var twitch_delay_ms: float = 0.0
## Nachzucken: Anteil des Treffers in Prozent; 0 = ohne Nachzucken.
var twitch_percent: float = 0.0


## Der Zuschlag der Statik nach dieser gelaufenen Strecke in Prozent: je volle Stufe, höchstens
## `static_max_percent`. Ohne Statik 0.
func get_static_bonus_percent(walked_px: float) -> float:
	if static_step_px <= 0.0:
		return 0.0
	var steps := floorf(maxf(0.0, walked_px) / static_step_px)
	return minf(steps * static_percent_per_step, static_max_percent)


## Ist die Statik nach dieser Strecke voll geladen (Entladung)?
func is_fully_charged(walked_px: float) -> bool:
	return static_max_percent > 0.0 and get_static_bonus_percent(walked_px) >= static_max_percent


func has_twitch() -> bool:
	return twitch_percent > 0.0
