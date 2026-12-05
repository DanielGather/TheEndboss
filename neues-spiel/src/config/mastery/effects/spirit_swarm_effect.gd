class_name SpiritSwarmEffect
extends AbilityUpgradeEffect
## Glutgeister-Form "Geisterschwarm" (Rang 4, PRD Talentbäume der Zauber 7.3): Jeder Geist macht
## weniger Schaden; dafür ruft jeder Kill der Geister einen Geist auf Zeit dazu, höchstens so viele
## wie die eigenen Geister (Funkenmeer Stufe 2: mehr) und zusammen höchstens eine Grenze. Der
## Schwarm wächst im Gedränge.

@export_group("Geisterschwarm")
## Schaden jedes Geists in Prozent (größer als 0, höchstens 100). Beispiel: 60.
@export var damage_percent: float = 60.0
## So lange lebt ein gerufener Geist, in Millisekunden (größer als 0; Langlebig verlängert).
## Beispiel: 6000.
@export var lifetime_ms: float = 6000.0
## Höchstens so viele gerufene Geister je eigenem Geist (mindestens 1). Beispiel: 1.
@export var per_spirit: int = 1
## Höchstens so viele Geister zusammen, eigene und gerufene (mindestens 1). Beispiel: 12.
@export var max_total: int = 12


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.form = EmberSpiritsTalents.Form.SWARM
	talents.swarm_damage_percent = damage_percent
	talents.swarm_lifetime_ms = maxf(talents.swarm_lifetime_ms, lifetime_ms)
	talents.swarm_per_spirit = maxi(talents.swarm_per_spirit, per_spirit)
	talents.swarm_max_total = maxi(talents.swarm_max_total, max_total)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_swarm(damage_percent, lifetime_ms, max_total)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	problems.append_array(ConfigChecks.find_positive_problems("lifetime_ms", lifetime_ms))
	if per_spirit < 1 or max_total < 1:
		problems.append("per_spirit und max_total müssen mindestens 1 sein.")
	return problems
