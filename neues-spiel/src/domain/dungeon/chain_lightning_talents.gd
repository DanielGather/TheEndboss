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
## - Formen des vierten Rangs (`form`): Wanderfunke (langsame Kette ohne feste Zahl, `ChainShape`),
##   Donnerkeil (Einschläge im ersten Ziel statt Sprüngen) und Gewitterwand (Linie statt Sprüngen,
##   beide `ChainLightningForms`), mit ihren Vertiefungen und Meisterkarten.
## - Kettenreaktion (`ChainReaction`), Überlast, Restladung, Sturmlauf, Auge des Sturms
##   (`ChainLightningStartSpell`).

## Die Form des vierten Rangs (eine Wahl; ohne Talent `NONE`).
enum Form { NONE, WANDERING_SPARK, THUNDERBOLT, THUNDER_WALL }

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
## Die Form des vierten Rangs.
var form: Form = Form.NONE
## Wanderfunke: Zeit von Sprung zu Sprung (ms), Verlust je Sprung und Ende in Prozent, Obergrenze.
var wander_step_ms: float = 0.0
var wander_loss_percent: float = 0.0
var wander_end_percent: float = 0.0
var wander_max_jumps: int = 0
## Dauerläufer: kleineres Ende des Wanderfunkens in Prozent; 0 = ohne.
var endurance_end_percent: float = 0.0
## Endlosfunke: springt auch auf schon getroffene Gegner; kleinerer Verlust je Sprung (0 = ohne).
var rejumps: bool = false
var endless_loss_percent: float = 0.0
## Donnerkeil: Schaden jedes weiteren Einschlags in Prozent des ersten.
var thunderbolt_percent: float = 0.0
## Hammerschlag: Prozentpunkte Krit-Chance mehr je weiterem Einschlag; 0 = ohne.
var crit_step_points: float = 0.0
## Weltendonner: Umkreis um das erste Ziel (0 = ohne) und Zuschlag dort in Prozent.
var world_thunder_radius_px: float = 0.0
var world_thunder_bonus_percent: float = 0.0
## Gewitterwand: Schaden in der Linie in Prozent des ersten Einschlags und Breite der Linie.
var wall_percent: float = 0.0
var wall_width_px: float = 0.0
## Sturmwand: Die Linie geht in beide Richtungen.
var wall_both_directions: bool = false
## Breite Front: Faktoren auf die Breite der Linie und die Dauer der Zustände ihrer Treffer.
var wall_width_factor: float = 1.0
var wall_status_duration_factor: float = 1.0
## Kettenreaktion: höchstens so viele Sprünge mehr je Wurf; 0 = ohne.
var reaction_max_jumps: int = 0
## Überlast: Zuschlag in Prozent, wenn ein Wurf höchstens `overload_max_targets` Gegner trifft.
var overload_percent: float = 0.0
var overload_max_targets: int = 0
## Restladung: so viel Prozent der vollen Abklingzeit spart ein Wurf ohne Krit; 0 = ohne.
var residual_cooldown_percent: float = 0.0
## Sturmlauf: Nach einem Blink ist der nächste Wurf sofort bereit.
var ready_after_blink: bool = false
## Auge des Sturms: Sprünge mehr im Stand; 0 = ohne.
var standing_extra_jumps: int = 0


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


## Springt die Kette in Zweigen weiter (ohne Form oder als Wanderfunke)? Donnerkeil und
## Gewitterwand springen nicht.
func jumps_in_branches() -> bool:
	return form == Form.NONE or form == Form.WANDERING_SPARK


func is_wandering() -> bool:
	return form == Form.WANDERING_SPARK


## Wanderfunke: Verlust je Sprung in Prozent (mit Endlosfunke der kleinere).
func get_wander_loss_percent() -> float:
	if endless_loss_percent <= 0.0:
		return wander_loss_percent
	return minf(wander_loss_percent, endless_loss_percent)


## Wanderfunke: Ende in Prozent des ersten Treffers (mit Dauerläufer das kleinere).
func get_wander_end_percent() -> float:
	if endurance_end_percent <= 0.0:
		return wander_end_percent
	return minf(wander_end_percent, endurance_end_percent)


## Gewitterwand: Breite der Linie mit Breiter Front.
func get_wall_width_px() -> float:
	return wall_width_px * wall_width_factor
