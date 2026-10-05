class_name HpThresholdPhase
extends RefCounted
## Eine Phase eines Bosses mit der Schwelle, ab der sie gilt (`HpThresholdPhase` in
## bossPhase.types.ts in TheIdle): aktiv, sobald das Leben (`hp / max_hp`) auf diese Schwelle oder
## darunter gefallen ist. Nur Daten, nach `create` nie verändert.

## Die Phase.
var phase: BossPhase.Phase
## Schwelle als Bruchteil des maximalen Lebens, 0 bis 1.
var hp_threshold: float


static func create(boss_phase: BossPhase.Phase, threshold: float) -> HpThresholdPhase:
	assert(
		threshold >= 0.0 and threshold <= 1.0, "Die Schwelle liegt zwischen 0 und 1: %f" % threshold
	)
	var phase_threshold := HpThresholdPhase.new()
	phase_threshold.phase = boss_phase
	phase_threshold.hp_threshold = threshold
	return phase_threshold
