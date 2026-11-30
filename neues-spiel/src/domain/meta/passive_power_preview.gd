class_name PassivePowerPreview
extends RefCounted
## Die Wert-Vorschau des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.6): wie sich Stärke, Schaden pro
## Sekunde und effektives Leben durch einen Knoten (oder einen ganzen Weg) ändern. Nach `compare`
## nie verändert.

const PERCENT: float = 100.0

## Änderung der Stärke in Punkten.
var power_change: float = 0.0
## Änderung des Schadens pro Sekunde in Prozent.
var dps_change_percent: float = 0.0
## Änderung des effektiven Lebens in Prozent.
var ehp_change_percent: float = 0.0


## Vergleicht zwei Messungen derselben Figur (`PlayerPower`): vorher und mit den Knoten.
static func compare(before: PlayerPowerResult, after: PlayerPowerResult) -> PassivePowerPreview:
	var preview := PassivePowerPreview.new()
	if before == null or after == null:
		return preview
	preview.power_change = after.power - before.power
	if before.dps > 0.0:
		preview.dps_change_percent = (after.dps / before.dps - 1.0) * PERCENT
	if before.ehp > 0.0:
		preview.ehp_change_percent = (after.ehp / before.ehp - 1.0) * PERCENT
	return preview


## Ändert sich überhaupt etwas?
func has_change() -> bool:
	return (
		not is_zero_approx(power_change)
		or not is_zero_approx(dps_change_percent)
		or not is_zero_approx(ehp_change_percent)
	)
