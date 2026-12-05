class_name PulseTalents
extends RefCounted
## Die Sonderverhalten der Pulsschlag-Talente (PRD Talentbäume der Zauber 6, nur im Dungeon),
## aufsummiert wie die übrigen Effekte (`AbilityEffectTally.pulse_talents`) und mit den Werten an
## den Pulsschlag gegeben (`EffectiveAbilityStats.pulse_talents`). Nur während des Aufsummierens
## verändert; ohne Talent stehen alle Werte auf 0 (= aus).
##
## - Schubwelle: Der Puls stößt jeden Getroffenen von der Mitte weg (`AbilityHit.push`, mit dem Zug
##   der Rune Strudel zusammengezählt).
## - Brandung: Ein weggestoßener Gegner, der gegen einen anderen prallt, verletzt beide
##   (`AbilityHit.impact`, `EnemyImpact`).
## - Kernhitze: Der Zustand aus der inneren Hälfte ist stärker (`AbilityHit.status_power_factor`).
## - Randglut: Der Rand macht mehr Schaden (`PulseWave`).
## - Taktgefühl: Jeder n-te Puls ist größer; Dornenschlag: Schaden an der Figur löst einen Puls aus
##   (beide `PulseStartSpell`).

## Schubwelle: so weit stößt der Puls jeden Getroffenen weg, in Einheiten; 0 = gar nicht.
var push_px: float = 0.0
## Brandung: der Aufprall der Gestoßenen; `null` = keiner.
var surf: ImpactEffect = null
## Kernhitze: so viel Prozent stärker ist der Zustand aus der inneren Hälfte; 0 = ohne.
var inner_status_percent: float = 0.0
## Randglut: Schaden am Rand in Prozent der Mitte; 0 = der Wert der Config.
var edge_damage_percent: float = 0.0
## Taktgefühl: jeder so vielte Puls ist größer; 0 = ohne.
var beat_every: int = 0
## Taktgefühl: so viel Prozent größer ist sein Radius.
var beat_radius_percent: float = 0.0
## Dornenschlag: Schaden des Pulses in Prozent eines Wurfs; 0 = ohne.
var thorn_damage_percent: float = 0.0
## Dornenschlag: höchstens ein Puls je so vielen Millisekunden.
var thorn_cooldown_ms: float = 0.0


## Der Schaden am Rand in Prozent der Mitte: der größere aus Config und Randglut.
func get_edge_damage_percent(config_percent: float) -> float:
	return maxf(config_percent, edge_damage_percent)


## Faktor auf den Radius des Pulses Nummer `pulse_number` (ab 1 gezählt): Taktgefühl macht jeden
## n-ten größer, sonst 1.
func get_beat_radius_factor(pulse_number: int) -> float:
	if beat_every <= 0 or pulse_number % beat_every != 0:
		return 1.0
	return 1.0 + beat_radius_percent / 100.0


## Faktor auf die Zustandsstärke eines Treffers, dessen nächster Punkt `gap_px` von der Mitte
## entfernt ist (Kernhitze in der inneren Hälfte, dieselbe Grenze wie die Meisterschaft
## Brennpunkt), sonst 1.
func get_status_power_factor(gap_px: float, radius_px: float) -> float:
	if inner_status_percent <= 0.0 or gap_px > radius_px / 2.0:
		return 1.0
	return 1.0 + inner_status_percent / 100.0


func has_thorns() -> bool:
	return thorn_damage_percent > 0.0
