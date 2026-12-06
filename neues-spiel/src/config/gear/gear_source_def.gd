class_name GearSourceDef
extends Resource
## Was eine Quelle von Ausrüstung geben kann (PRD Item-Affixe 4.5): die Tier-Fenster je Stufe und
## ab wann Stückzahl-Affixe fallen. Ein Dungeon hat sie an seiner `GearDropConfig`, ein Boss an
## seiner `BossLootTable`; die Stufe ist dort die Dungeon- und hier die Boss-Stufe. Der beste Tier
## einer Quelle (die Herkunfts-Grenze beim Umschmieden) folgt aus ihren Fenstern.

@export_group("Tier-Fenster")
## Die Fenster, aufsteigend nach `from_tier`; das erste beginnt bei Stufe 1.
@export var windows: Array[GearTierWindowDef] = []

@export_group("Stückzahl-Affixe")
## Welche Stückzahl-Affixe hier fallen und ab welcher Stufe. Leer = keiner.
@export var count_affix_gates: Array[GearCountAffixGate] = []


## Das Fenster dieser Stufe: das letzte, das schon begonnen hat.
func get_window(tier: int) -> GearTierWindowDef:
	var current := windows[0]
	for window in windows:
		if window.from_tier <= tier:
			current = window
	return current


## Der beste Tier, den diese Quelle auf irgendeiner Stufe gibt.
func get_best_tier() -> int:
	var best := GearAffixDef.TIER_COUNT
	for window in windows:
		best = mini(best, window.best_tier)
	return best


## Der schlechteste Tier, den diese Quelle auf irgendeiner Stufe gibt.
func get_worst_tier() -> int:
	var worst := 1
	for window in windows:
		worst = maxi(worst, window.worst_tier)
	return worst


## Kann dieser Stückzahl-Affix hier auf dieser Stufe fallen?
func allows_count_affix(affix_id: StringName, tier: int) -> bool:
	for gate in count_affix_gates:
		if gate.affix_id == affix_id:
			return tier >= gate.from_tier
	return false


## Die Stückzahl-Affixe, die hier auf irgendeiner Stufe fallen.
func get_count_affix_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for gate in count_affix_gates:
		ids.append(gate.affix_id)
	return ids


## Prüft sich selbst (Regel 8). Ob es die Affixe gibt, prüft der `GearContentCheck`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if windows.is_empty():
		problems.append("windows darf nicht leer sein.")
		return problems
	for window_index in windows.size():
		var window := windows[window_index]
		if window == null:
			problems.append("windows[%d] fehlt." % window_index)
			return problems
		for problem in window.validate():
			problems.append("windows[%d]: %s" % [window_index, problem])
		if window_index > 0 and window.from_tier <= windows[window_index - 1].from_tier:
			problems.append(
				(
					"windows[%d]: from_tier (%d) muss über dem vorigen (%d) liegen."
					% [window_index, window.from_tier, windows[window_index - 1].from_tier]
				)
			)
	if windows[0].from_tier != 1:
		problems.append(
			"Das erste Fenster muss bei Stufe 1 beginnen (beginnt bei %d)." % windows[0].from_tier
		)
	var seen_ids: Array[StringName] = []
	for gate_index in count_affix_gates.size():
		var gate := count_affix_gates[gate_index]
		if gate == null:
			problems.append("count_affix_gates[%d] fehlt." % gate_index)
			continue
		for problem in gate.validate():
			problems.append("count_affix_gates[%d]: %s" % [gate_index, problem])
		if seen_ids.has(gate.affix_id):
			problems.append('count_affix_gates: "%s" kommt mehrfach vor.' % gate.affix_id)
		seen_ids.append(gate.affix_id)
	return problems
