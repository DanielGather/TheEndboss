class_name StatBreakdown
extends RefCounted
## Aufschlüsselung eines Endwerts, damit die UI zeigen kann, woher er kommt (StatBreakdown in
## TheIdle). `total` ist bereits auf die Grenzen aus der `CharacterConfig` begrenzt, die Boni
## davor nicht.

var base: float
var flat_bonus: float
var percent_bonus: float
var total: float


static func create(
	base_value: float, flat_bonus_sum: float, percent_bonus_sum: float, clamped_total: float
) -> StatBreakdown:
	var breakdown := StatBreakdown.new()
	breakdown.base = base_value
	breakdown.flat_bonus = flat_bonus_sum
	breakdown.percent_bonus = percent_bonus_sum
	breakdown.total = clamped_total
	return breakdown
