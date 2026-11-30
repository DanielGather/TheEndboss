extends GutTest

# Neu (PRD Balancing-Leiter Härtung 3): Die Grenzen des Budgets je Quelle sind eingefroren. Ein
# roter Budget-Test wird durch Drosseln der Power-Quelle behoben, nie durch Anheben der Grenze
# (CLAUDE.md Punkt 13). Dieser Test schlägt fehl, sobald die eingecheckte .tres von den
# beschlossenen Werten abweicht.

const LADDER_PATH: String = "res://src/config/balancing/balancing_ladder.tres"

# Nur mit Daniels Freigabe ändern, siehe CLAUDE.md Punkt 13.
# Entscheidung vom 29.11.2026 (PRD Stäbe/Runen/Passivbaum 0 und 9.4): „Stab und Runen“ ist eine
# eigene, vierte Quelle. Ausrüstung 55 %, Talente 18 %, Passivbaum 12 %, Stab und Runen 15 %.
# Vorher (Entscheidung vom 14.11.2026, PRD Balancing-Leiter 8): 60 / 20 / 15 %.
const GEAR_MAX_SHARE: float = 0.55
const TALENTS_MAX_SHARE: float = 0.18
const PASSIVE_TREE_MAX_SHARE: float = 0.12
const STAFF_RUNES_MAX_SHARE: float = 0.15


func test_the_budget_limits_match_the_decided_values() -> void:
	var ladder := load(LADDER_PATH) as BalancingLadderConfig

	assert_almost_eq(ladder.gear_max_share, GEAR_MAX_SHARE, 0.0001, "gear_max_share")
	assert_almost_eq(ladder.talents_max_share, TALENTS_MAX_SHARE, 0.0001, "talents_max_share")
	assert_almost_eq(
		ladder.passive_tree_max_share, PASSIVE_TREE_MAX_SHARE, 0.0001, "passive_tree_max_share"
	)
	assert_almost_eq(
		ladder.staff_runes_max_share, STAFF_RUNES_MAX_SHARE, 0.0001, "staff_runes_max_share"
	)


func test_the_four_limits_add_up_to_everything() -> void:
	# Die vier Quellen teilen sich, was über die Grundwerte hinausgeht.
	assert_almost_eq(
		GEAR_MAX_SHARE + TALENTS_MAX_SHARE + PASSIVE_TREE_MAX_SHARE + STAFF_RUNES_MAX_SHARE,
		1.0,
		0.0001
	)
