class_name PlayerPowerResult
extends RefCounted
## Die Spielerstärke und ihre Teile (PRD_Dungeon_Skalierung 11.1): Schaden pro Sekunde, effektive
## Lebenspunkte und die daraus berechnete Power. Nach `create` nie verändert.

## Die Kennzahl der Stärke (normiert und gerundet, wie `PowerConfig` es sagt).
var power: float
## Schaden pro Sekunde der Fähigkeit mit Krit.
var dps: float
## Effektive Lebenspunkte (Leben plus Regeneration, mit Lebensraub).
var ehp: float


static func create(power_value: float, dps_value: float, ehp_value: float) -> PlayerPowerResult:
	var result := PlayerPowerResult.new()
	result.power = power_value
	result.dps = dps_value
	result.ehp = ehp_value
	return result
