class_name BeaconEffect
extends AbilityUpgradeEffect
## Glutstrahl-Form "Leuchtfeuer" (Rang 4, PRD Talentbäume der Zauber 7.2): Der Strahl löst sich vom
## Ziel und kreist um die Figur, mit voller Reichweite. Jeder Gegner, den er überstreicht, nimmt
## einen vollen Treffer mit dem Schaden mehrerer Takte ohne Hitze (eigener Krit-Wurf), höchstens
## einmal je Runde. Er brennt, solange ein Gegner in Reichweite ist; die Figur ist nicht langsamer.

@export_group("Leuchtfeuer")
## Eine Runde in Millisekunden, mit Abklingzeitverringerung kürzer wie der Takt (größer als 0).
## Beispiel: 2000.
@export var round_ms: float = 2000.0
## Schaden je Gegner und Runde in Takten ohne Hitze (mindestens 1). Beispiel: 5.
@export var tick_count: int = 5


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.form = EmberBeamTalents.Form.BEACON
	talents.beacon_round_ms = maxf(talents.beacon_round_ms, round_ms)
	talents.beacon_tick_count = maxi(talents.beacon_tick_count, tick_count)
	talents.beacon_beams = maxi(talents.beacon_beams, 1)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_beacon(round_ms, tick_count)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("round_ms", round_ms)
	if tick_count < 1:
		problems.append("tick_count muss mindestens 1 sein (ist %d)." % tick_count)
	return problems
