class_name LingeringAreaEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Verweilen (PRD Kettenblitz/Pulsschlag 6, Etappe 8): Die Fläche eines Pulses
## bleibt als brennender Boden liegen (`EmberPuddleField`, dieselbe Klasse wie die Feuerpfützen),
## so groß wie der Puls, und brennt jeden Gegner darin in Takten mit einem Anteil des Schadens in
## der Mitte. Seine Takte tragen `is_burn` (kein Treffer, kein Zustand), aber das Element des
## Zaubers und den Elementfaktor. Mehrere zählen nicht doppelt: Es gilt der längste Boden.

## Wie der Boden brennt: Dauer, Takt, Anteil des Treffers je Takt, Lebensraub, höchstens so viele
## zugleich und sein Aussehen. `radius_px` gilt hier nicht: Der Boden ist so groß wie der Puls.
@export var ground: FirePuddleParams = null


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_lingering(ground)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_lingering(
		ground.duration_ms / 1000.0, ground.damage_percent * 1000.0 / ground.tick_ms
	)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if ground == null:
		problems.append("ground fehlt (ohne Boden wirkt die Rune nicht).")
		return problems
	for ground_problem in ground.validate():
		problems.append("ground: %s" % ground_problem)
	return problems


## Wirkt nur mit einer Fläche (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.AREA


## Mehrere zählen nicht doppelt: Glaskern und Gefräßig verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false
