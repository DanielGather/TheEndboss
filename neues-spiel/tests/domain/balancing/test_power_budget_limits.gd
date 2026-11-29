extends GutTest

# Neu (PRD Balancing-Leiter Härtung 3): Die Grenzen des Budgets je Quelle sind eingefroren. Ein
# roter Budget-Test wird durch Drosseln der Power-Quelle behoben, nie durch Anheben der Grenze
# (CLAUDE.md Punkt 13). Dieser Test schlägt fehl, sobald die eingecheckte .tres von den
# beschlossenen Werten abweicht.

const LADDER_PATH: String = "res://src/config/balancing/balancing_ladder.tres"

# Nur mit Daniels Freigabe ändern, siehe CLAUDE.md Punkt 13.
# Entscheidung vom 14.11.2026 (PRD Balancing-Leiter 8): Ausrüstung 60 %, Talente 20 %,
# Passivbaum (früher Meilensteine) 15 %.
const GEAR_MAX_SHARE: float = 0.6
const TALENTS_MAX_SHARE: float = 0.2
const PASSIVE_TREE_MAX_SHARE: float = 0.15
# Entscheidung vom 29.11.2026 (PRD Stäbe/Runen/Passivbaum 0 und 9.4 Schritt 2): „Stab und Runen“
# ist eine eigene Quelle mit 15 %. Die drei alten Grenzen folgen in Etappe 9 (55 / 18 / 12 %).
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
