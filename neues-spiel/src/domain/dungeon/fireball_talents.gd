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
## - Brand: Getroffene Gegner brennen eine Zeit lang (Schaden in Takten, `EnemyBurn`).
## - Bumerang: Am Ende seiner Bahn kehrt der Feuerball um und fliegt zur Figur zurück; auf dem
##   Rückweg trifft er mit weniger Schaden.
## - Sonnenfeuer: größer, durchschlägt alle Gegner (Tempo und Abklingzeit stehen in der Summe).
## - Splitterglut: zerfällt beim ersten Treffer in Splitter (`FireballShatter`).
## - Glutsamen: hinterlässt bei jedem direkten Treffer eine Feuerpfütze (`EmberPuddleField`).
##
## Die Meisterkarten (Rang 5, Level-up-Karten mit `required_mastery_nodes`) tragen sich hier ein:
## Korona (Flammenschweif hinter dem Feuerball), Splitterregen (`shard_resplit_count`) und
## Flächenbrand (größere Pfützen, die verschmelzen).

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
## Brand: wie lange ein getroffener Gegner brennt (ms); 0 = kein Brand.
var burn_duration_ms: float = 0.0
## Brand: Schaden je Sekunde in Prozent des entzündenden Treffers.
var burn_damage_per_s_percent: float = 0.0
## Brand: Abstand der Schadenstakte (ms).
var burn_tick_ms: float = 0.0
## Brand: wie stark der Brandschaden Lebensraub auslöst (1 = voll).
var burn_lifesteal_coefficient: float = 0.0
## Brand: Farbton des brennenden Gegners.
var burn_tint: Color = Color.WHITE
## Bumerang: Schaden auf dem Rückweg in Prozent; 0 = kein Bumerang.
var boomerang_return_damage_percent: float = 0.0
## Bumerang: wie nah der zurückkehrende Feuerball der Figur kommen muss, um zu erlöschen.
var boomerang_catch_radius_px: float = 0.0
## Sonnenfeuer: Faktor auf Trefferkreis und Bild (1 = normal).
var size_multiplier: float = 1.0
## Sonnenfeuer: durchschlägt jeden Gegner (endet nie an einem Treffer).
var pierces_all: bool = false
## Splitterglut: die Werte der Splitter; `null` = kein Zerfall.
var shatter: ShatterEffect = null
## Splitterglut: in wie viele Splitter ein Splitter bei seinem Treffer noch einmal zerfällt; 0 = gar
## nicht (Meisterkarte Splitterregen).
var shard_resplit_count: int = 0
## Glutsamen: die Werte der Feuerpfützen; `null` = keine.
var ember_seed: FirePuddleParams = null
## Korona: die Werte des Flammenschweifs (Pfützen entlang der Bahn); `null` = keiner.
var korona_trail: FirePuddleParams = null
## Korona: Strecke zwischen zwei Pfützen des Schweifs in Einheiten.
var korona_drop_interval_px: float = 0.0
## Flächenbrand: größerer Radius der Pfützen von Glutsamen in Prozent.
var puddle_radius_bonus_percent: float = 0.0
## Flächenbrand: Verschmelzen Pfützen, die sich berühren?
var puddles_merge: bool = false
## Flächenbrand: so viel länger brennt eine verschmolzene Pfütze als eine neue (ms).
var puddle_merge_extra_ms: float = 0.0
## Flächenbrand: größter Radius einer verschmolzenen Pfütze als Vielfaches des Grundradius.
var puddle_max_radius_multiplier: float = 1.0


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


func set_burn(
	duration_ms: float,
	damage_per_s_percent: float,
	tick_ms: float,
	lifesteal_coefficient: float,
	tint: Color
) -> void:
	burn_duration_ms = duration_ms
	burn_damage_per_s_percent = damage_per_s_percent
	burn_tick_ms = tick_ms
	burn_lifesteal_coefficient = lifesteal_coefficient
	burn_tint = tint


func set_boomerang(return_damage_percent: float, catch_radius_px: float) -> void:
	boomerang_return_damage_percent = return_damage_percent
	boomerang_catch_radius_px = catch_radius_px


func set_sunfire(size_factor: float) -> void:
	size_multiplier = size_factor
	pierces_all = true


func set_korona(trail: FirePuddleParams, drop_interval_px: float) -> void:
	korona_trail = trail
	korona_drop_interval_px = drop_interval_px


func set_wildfire(
	radius_bonus_percent: float, merges: bool, merge_extra_ms: float, max_radius_multiplier: float
) -> void:
	puddle_radius_bonus_percent = radius_bonus_percent
	puddles_merge = merges
	puddle_merge_extra_ms = merge_extra_ms
	puddle_max_radius_multiplier = max_radius_multiplier


func has_burn() -> bool:
	return burn_duration_ms > 0.0


func has_boomerang() -> bool:
	return boomerang_return_damage_percent > 0.0


## Der Faktor auf den Schaden auf dem Rückweg (Bumerang).
func get_return_damage_factor() -> float:
	return boomerang_return_damage_percent / 100.0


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
