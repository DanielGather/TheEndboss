class_name BossLootClaimState
extends RefCounted
## Der Teil des Spielstands, den das Abholen von Boss-Beute liest und schreibt: das Lager und der
## Zähler für die Instanz-IDs (Beschluss 27). `BossLootClaim.apply_boss_loot_claim` verändert ihn
## nie, es gibt einen neuen zurück.

## Items im Lager (die Beute landet hier).
var holdings: ItemHoldings
## Wie oft schon Boss-Beute abgeholt wurde. Nie negativ, sinkt nie. Die nächste Beute bekommt die
## Instanz-ID `boss-loot-<Zähler>`.
var boss_loot_claim_count: int


static func create(item_holdings: ItemHoldings, claim_count: int) -> BossLootClaimState:
	assert(item_holdings != null, "Der Beute-Zustand braucht den Besitz.")
	assert(claim_count >= 0, "Der Zähler der Beute-Abholungen ist nie negativ: %d" % claim_count)
	var state := BossLootClaimState.new()
	state.holdings = item_holdings
	state.boss_loot_claim_count = claim_count
	return state
