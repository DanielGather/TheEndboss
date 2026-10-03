class_name LevelCurve
extends RefCounted
## Reine Levelkurve (leveling.ts in TheIdle). Die Kurve kennt keinen einzelnen Skill: Welcher Skill
## welche Kurve hat, steht in der `SkillConfig` und kommt über `GameContent.get_level_curve()`.
##
## Eine Kurve besteht aus den kumulierten XP-Schwellen. `xp_to_reach_level(level)` ist die XP-Summe,
## ab der man `level` erreicht hat (Level 1 = 0 XP).

## Länge der Standardkurve (die ursprüngliche Formelkurve aller Skills).
const DEFAULT_MAX_LEVEL: int = 99

## Höchstes erreichbares Level dieser Kurve.
var max_level: int
## Kumulierte XP je Level, Index 0 = Level 1.
var _cumulative_xp: Array[int]


## Die ursprüngliche Formelkurve: xp_to_reach_level(l) = Summe floor(50 * i^1.4) für i in [1, l).
static func build_formula_curve(curve_max_level: int) -> LevelCurve:
	var cumulative_xp: Array[int] = [0]
	for level in range(1, curve_max_level):
		var xp_for_this_step := floori(50.0 * pow(level, 1.4))
		cumulative_xp.append(cumulative_xp[level - 1] + xp_for_this_step)
	return _create(curve_max_level, cumulative_xp)


## Eine Kurve aus einer expliziten Liste "XP bis zum nächsten Level" (Index 0 = Level 1 -> 2), für
## Skills mit einzeln einstellbarer XP je Level statt einer Formel.
static func build_table_curve(xp_per_step: Array[int]) -> LevelCurve:
	var cumulative_xp: Array[int] = [0]
	for step_xp in xp_per_step:
		cumulative_xp.append(cumulative_xp[cumulative_xp.size() - 1] + step_xp)
	return _create(xp_per_step.size() + 1, cumulative_xp)


static func default_curve() -> LevelCurve:
	return build_formula_curve(DEFAULT_MAX_LEVEL)


static func _create(curve_max_level: int, cumulative_xp: Array[int]) -> LevelCurve:
	var curve := LevelCurve.new()
	curve.max_level = curve_max_level
	curve._cumulative_xp = cumulative_xp
	return curve


## Levels außerhalb von 1..max_level werden auf diesen Bereich begrenzt.
func xp_to_reach_level(level: int) -> int:
	return _cumulative_xp[clampi(level, 1, max_level) - 1]


func level_for_xp(xp: int) -> int:
	var level := 1
	while level < max_level and xp_to_reach_level(level + 1) <= xp:
		level += 1
	return level


## Die XP-Schwelle des nächsten Levels, oder null auf dem höchsten Level (dort gibt es keins).
func xp_for_next_level(current_level: int) -> Variant:
	if current_level >= max_level:
		return null
	return xp_to_reach_level(current_level + 1)


func apply_xp(current_xp: int, current_level: int, xp_gained: int) -> XpApplication:
	var new_xp := current_xp + xp_gained
	var new_level := level_for_xp(new_xp)
	return XpApplication.create(new_xp, new_level, new_level > current_level)


## Anteil (0..1) des Wegs von der Schwelle des Levels bis zur Schwelle des nächsten. Auf dem
## höchsten Level immer 1.
func xp_progress_fraction(xp: int, level: int) -> float:
	if level >= max_level:
		return 1.0
	var current_threshold := xp_to_reach_level(level)
	var next_threshold := xp_to_reach_level(level + 1)
	return float(xp - current_threshold) / float(next_threshold - current_threshold)
