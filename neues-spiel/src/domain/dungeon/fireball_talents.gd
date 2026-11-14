class_name FireballTalents
extends RefCounted
## Die Sonderverhalten der Feuerball-Talente (PRD Feuerball-Talentbaum 5, neu, ohne Vorbild in
## TheIdle), aufsummiert wie die übrigen Effekte (`AbilityEffectTally.fireball_talents`) und von
## `AbilityStats` an die Werte des Feuerballs gehängt. Jeder Feuerball nimmt sie beim Abschuss mit
## (`FireballFlight.talents`) und gibt sie an seine Treffer weiter (`AbilityHit.talents`). Nur
## während des Aufsummierens verändert; ohne Talent stehen alle Werte auf 0 (= aus).
##
## - Versengen: Getroffene Gegner nehmen eine Zeit lang mehr Schaden aus allen Quellen.
## - Weitschuss: Je Strecke, die der Feuerball geflogen ist, mehr Schaden, mit Obergrenze.
## - Rückstoß: Der getroffene Gegner wird in Flugrichtung weggestoßen.

## Versengen: wie lange ein getroffener Gegner versengt bleibt (ms); 0 = kein Versengen.
var scorch_duration_ms: float = 0.0
## Versengen: wie viel mehr Schaden ein versengter Gegner nimmt, in Prozent.
var scorch_damage_taken_percent: float = 0.0
## Versengen: Farbton des versengten Gegners.
var scorch_tint: Color = Color.WHITE
## Weitschuss: Strecke je Stufe in Einheiten; 0 = kein Weitschuss.
var long_shot_step_px: float = 0.0
## Weitschuss: Zuschlag auf den Schaden je volle Stufe, in Prozent.
var long_shot_percent_per_step: float = 0.0
## Weitschuss: höchster Zuschlag in Prozent.
var long_shot_max_percent: float = 0.0
## Rückstoß: wie weit der getroffene Gegner weggestoßen wird, in Einheiten; 0 = kein Rückstoß.
var knockback_px: float = 0.0


func set_scorch(duration_ms: float, damage_taken_percent: float, tint: Color) -> void:
	scorch_duration_ms = duration_ms
	scorch_damage_taken_percent = damage_taken_percent
	scorch_tint = tint


func set_long_shot(step_px: float, percent_per_step: float, max_percent: float) -> void:
	long_shot_step_px = step_px
	long_shot_percent_per_step = percent_per_step
	long_shot_max_percent = max_percent


func set_knockback(distance_px: float) -> void:
	knockback_px = distance_px


func has_scorch() -> bool:
	return scorch_duration_ms > 0.0


## Der Faktor auf den Schaden nach dieser Flugstrecke (Weitschuss): je volle Stufe der Zuschlag,
## höchstens `long_shot_max_percent`. Ohne Weitschuss 1.
func get_long_shot_factor(distance_px: float) -> float:
	if long_shot_step_px <= 0.0:
		return 1.0
	var steps := floorf(maxf(0.0, distance_px) / long_shot_step_px)
	var bonus_percent := minf(steps * long_shot_percent_per_step, long_shot_max_percent)
	return 1.0 + bonus_percent / 100.0
