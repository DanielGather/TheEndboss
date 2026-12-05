class_name WanderingSparkEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Wanderfunke" (Rang 4, Form, PRD Talentbäume der Zauber 5): Die Kette springt
## langsamer, dafür ohne feste Zahl: Jeder Sprung kommt eine Zeit nach dem vorigen und macht weniger
## als er; sie endet, sobald ein Sprung unter einen Anteil des ersten Treffers fiele. Sprünge der
## Rune Verzweigung und von Auge des Sturms kommen danach noch dazu. Die Obergrenze hält eine Kette
## auf, die nicht schwächer wird (Leitfähig in einer geschockten Gruppe, Endlosfunke).

@export_group("Wanderfunke")
## Zeit von einem Sprung zum nächsten in Millisekunden (größer als 0). Beispiel: 150.
@export var step_ms: float = 150.0
## So viel Prozent weniger als der vorige Treffer macht jeder Sprung (größer als 0, höchstens
## 100). Ersetzt den Sprung-Anteil der Config. Beispiel: 10.
@export var loss_percent: float = 10.0
## Die Kette endet, sobald ein Sprung unter so viel Prozent des ersten Treffers fiele (größer als
## 0, höchstens 100). Beispiel: 20.
@export var end_percent: float = 20.0
## Höchstens so viele Sprünge je Zweig, auch wenn der Schaden nicht sinkt (mindestens 1).
## Beispiel: 30.
@export var max_jumps: int = 30


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.form = ChainLightningTalents.Form.WANDERING_SPARK
	talents.wander_step_ms = step_ms
	talents.wander_loss_percent = loss_percent
	talents.wander_end_percent = end_percent
	talents.wander_max_jumps = max_jumps


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_wandering_spark(
		step_ms, loss_percent, end_percent
	)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("step_ms", step_ms)
	problems.append_array(_find_percent_problems(loss_percent))
	problems.append_array(_find_percent_problems(end_percent))
	if max_jumps < 1:
		problems.append("max_jumps muss mindestens 1 sein.")
	return problems
