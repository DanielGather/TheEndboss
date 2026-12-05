class_name EmberTrailEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Glutfährte" (Rang 6, PRD Talentbäume der Zauber 7.3): Gegner auf der Linie
## von der Figur zum Ziel eines Sturzes (mit Irrlichtern: der Kugel) nehmen einen Anteil des Stoßes
## als Nebentakt, ohne Krit; der Zustand wirkt wie bei einem Stoß. Höchstens so viele je Sturz.

@export_group("Glutfährte")
## Breite der Linie (größer als 0). Beispiel: 30.
@export var width_px: float = 30.0
## Schaden in Prozent des Stoßes (größer als 0, höchstens 100). Beispiel: 30.
@export var damage_percent: float = 30.0
## Höchstens so viele Gegner je Sturz (mindestens 1). Beispiel: 4.
@export var max_targets: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.trail_width_px = maxf(talents.trail_width_px, width_px)
	talents.trail_damage_percent = maxf(talents.trail_damage_percent, damage_percent)
	talents.trail_max_targets = maxi(talents.trail_max_targets, max_targets)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_trail(width_px, damage_percent, max_targets)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("width_px", width_px)
	problems.append_array(_find_percent_problems(damage_percent))
	if max_targets < 1:
		problems.append("max_targets muss mindestens 1 sein (ist %d)." % max_targets)
	return problems
