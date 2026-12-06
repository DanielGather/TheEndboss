class_name DamageMeterAmount
extends RefCounted
## Eine Summe je Quelle in der Auswertung (PRD Damage-Meter A3, E5): geheiltes Leben je Heilquelle
## (`PlayerVitals.SOURCE_*`) oder von der eigenen Barriere geschluckter Schaden. Nach `create`
## nie verändert.

## Die Quelle (Heilung: `PlayerVitals.SOURCE_*`; Absorb: `DamageMeterTally.ABSORB_*`).
var source_id: StringName
## Die Summe (Leben bzw. Schaden).
var amount: float


static func create(amount_source_id: StringName, total: float) -> DamageMeterAmount:
	var summed := DamageMeterAmount.new()
	summed.source_id = amount_source_id
	summed.amount = total
	return summed
