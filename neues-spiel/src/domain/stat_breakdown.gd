class_name StatBreakdown
extends RefCounted
## Aufschlüsselung eines Endwerts, damit die UI zeigen kann, woher er kommt (StatBreakdown in
## TheIdle). `total` ist bereits auf die Grenzen aus der `CharacterConfig` begrenzt, die Boni
## davor nicht.

var base: float
var flat_bonus: float
var percent_bonus: float
var total: float
## Der Teil von `flat_bonus`, den Rahmen (Juwelier) beitragen. Schon in `flat_bonus` enthalten, nur
## für die Anzeige getrennt.
var frame_bonus: float
## Der Teil von `flat_bonus`, den die Account-Meilensteine beitragen. Schon in `flat_bonus`
## enthalten, nur für die Anzeige getrennt.
var milestone_bonus: float


static func create(
	base_value: float,
	flat_bonus_sum: float,
	percent_bonus_sum: float,
	clamped_total: float,
	frame_bonus_sum: float = 0.0,
	milestone_bonus_sum: float = 0.0
) -> StatBreakdown:
	var breakdown := StatBreakdown.new()
	breakdown.base = base_value
	breakdown.flat_bonus = flat_bonus_sum
	breakdown.percent_bonus = percent_bonus_sum
	breakdown.total = clamped_total
	breakdown.frame_bonus = frame_bonus_sum
	breakdown.milestone_bonus = milestone_bonus_sum
	return breakdown
