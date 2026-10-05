class_name BossPhase
extends RefCounted
## Die Phasen eines Bosses nach seinem Leben (`getPhaseByHpPercent` in bossPhase.utils.ts in
## TheIdle, `BossPhaseNumber` in bossPhase.types.ts): welche Phase zu einem Bruchteil des Lebens
## gehört und, weil ein Phasenwechsel einseitig ist (PRD Abschnitt 4, "Phasenübergänge"), die
## höchste erreichte Phase. Reine Funktionen, kein Node; die Schwellen kommen als Parameter aus der
## Config.

## Die Phase eines Kampfes. Die Zahl ist die Reihenfolge: Eine höhere Phase kommt später.
enum Phase {
	ONE = 1,
	TWO = 2,
	THREE = 3,
}


## Die höchste Phase, deren Schwelle das Leben erreicht hat (`hp_fraction <= Schwelle`). Erreicht es
## keine, gilt die niedrigste Phase der Liste, bei einer leeren Liste Phase 1. Die Reihenfolge der
## Liste ist gleichgültig, die Liste bleibt unverändert.
static func get_phase_by_hp_percent(hp_fraction: float, phases: Array[HpThresholdPhase]) -> Phase:
	var reached: HpThresholdPhase = null
	var lowest: HpThresholdPhase = null
	for candidate in phases:
		if lowest == null or candidate.phase < lowest.phase:
			lowest = candidate
		if hp_fraction > candidate.hp_threshold:
			continue
		if reached == null or candidate.phase > reached.phase:
			reached = candidate

	if reached != null:
		return reached.phase
	if lowest != null:
		return lowest.phase
	return Phase.ONE


## Die Phase nach einem Schritt: die höhere aus der bisherigen und der, die zum Leben gehört. Ein
## Wechsel ist einseitig, heilt der Boss, bleibt er in der Phase, die er erreicht hat; ein großer
## Treffer darf Phasen überspringen.
static func advance(
	current_phase: Phase, hp_fraction: float, phases: Array[HpThresholdPhase]
) -> Phase:
	var phase_for_hp := get_phase_by_hp_percent(hp_fraction, phases)
	return maxi(current_phase, phase_for_hp) as Phase
