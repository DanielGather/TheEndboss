class_name ConditionSnapshot
extends RefCounted
## Die Zustände eines Gegners (oder des Bosses) in einem Bild, nur so viel, wie die Ansicht für Töne
## und Höhepunkte braucht (PRD Elemente und Zustände 6.5, Etappe 7a). Zwei Bilder verglichen
## (`get_changes_since`) ergeben, was neu ist: Nur steigende Flanken zählen, damit nicht jeder
## Feuer-Treffer an einem brennenden Gegner klingt. Nach `of_enemy`/`of_boss_target` nie verändert.

## Was sich seit dem letzten Bild geändert hat.
enum Change {
	## Er brennt (vorher nicht).
	BURN_STARTED,
	## Er ist unterkühlt (vorher keine Kälte), aber nicht gleich eingefroren.
	CHILL_STARTED,
	## Er ist eingefroren (am Boss: spröde).
	FROZE,
	## Er ist aufgetaut (am Boss: nicht mehr spröde).
	THAWED,
	## Er ist geschockt (vorher nicht).
	SHOCK_STARTED,
	## Ein Krit hat ihn im Schock getroffen.
	SHOCK_CRIT,
	## Ein Lauffeuer ist auf ihn übergesprungen.
	BURN_CAUGHT,
	## Eine Frostlanze hat sein Eis zersplittert (PRD Zauber, Auslöser, Runenwörter, Etappe 5).
	SHATTERED,
}

var is_burning: bool = false
## Kälte über 0 oder eingefroren (am Boss: Frost in der Leiste).
var is_chilled: bool = false
## Eingefroren (am Boss: spröde).
var is_frozen: bool = false
var is_shocked: bool = false
var shock_crits: int = 0
var burn_catches: int = 0
## Wie oft er zersplittert ist (`EnemyChill.shatter_count`).
var shatters: int = 0
## Wo der zuletzt übergesprungene Brand herkam.
var burn_caught_from: Vector2 = Vector2.ZERO


## Ein Schlüssel der Zustände eines Gegners, der sich mit jeder möglichen Änderung ändert (Brand,
## Kälte, eingefroren, Schock, gezählte Krits, Lauffeuer und Zersplittern). Billig je Bild: Nur wenn
## er sich
## ändert, braucht die Ansicht einen neuen Schnappschuss (Leistung, 150 Gegner je Bild). 0 = nichts.
static func key_of_enemy(conditions: EnemyConditions) -> int:
	var key := 1 if conditions.burn.is_burning() else 0
	if conditions.chill.chill > 0.0:
		key |= 2
	if conditions.chill.is_frozen():
		key |= 4
	if conditions.shock.is_shocked():
		key |= 8
	return (
		key
		| (conditions.shock.crits_taken << 4)
		| (conditions.burn.catch_count << 32)
		| (conditions.chill.shatter_count << 52)
	)


## Die Zustände eines Gegners im Dungeon.
static func of_enemy(conditions: EnemyConditions) -> ConditionSnapshot:
	var snapshot := ConditionSnapshot.new()
	snapshot.is_burning = conditions.burn.is_burning()
	snapshot.is_frozen = conditions.chill.is_frozen()
	snapshot.is_chilled = conditions.chill.chill > 0.0 or snapshot.is_frozen
	snapshot.is_shocked = conditions.shock.is_shocked()
	snapshot.shock_crits = conditions.shock.crits_taken
	snapshot.burn_catches = conditions.burn.catch_count
	snapshot.burn_caught_from = conditions.burn.caught_from
	snapshot.shatters = conditions.chill.shatter_count
	return snapshot


## Die Zustände eines Ziels im Boss-Kampf (`null` = keine): Frost in der Leiste zählt als Kälte,
## spröde als eingefroren. Lauffeuer und gezählte Krits gibt es dort nicht.
static func of_boss_target(target: BossConditions.TargetConditions) -> ConditionSnapshot:
	var snapshot := ConditionSnapshot.new()
	if target == null:
		return snapshot
	snapshot.is_burning = target.burn.is_burning()
	snapshot.is_frozen = target.frost.is_brittle()
	snapshot.is_chilled = target.frost.frost > 0.0 or snapshot.is_frozen
	snapshot.is_shocked = target.shock.is_shocked()
	return snapshot


## Was seit `before` neu ist (`null` = vorher nichts, z. B. ein neuer Gegner).
func get_changes_since(before: ConditionSnapshot) -> Array[Change]:
	var previous := before if before != null else ConditionSnapshot.new()
	var changes: Array[Change] = []
	if is_burning and not previous.is_burning:
		changes.append(Change.BURN_STARTED)
	if is_chilled and not previous.is_chilled and not is_frozen:
		changes.append(Change.CHILL_STARTED)
	if is_frozen and not previous.is_frozen:
		changes.append(Change.FROZE)
	if previous.is_frozen and not is_frozen:
		changes.append(Change.THAWED)
	if is_shocked and not previous.is_shocked:
		changes.append(Change.SHOCK_STARTED)
	if shock_crits > previous.shock_crits:
		changes.append(Change.SHOCK_CRIT)
	if burn_catches > previous.burn_catches:
		changes.append(Change.BURN_CAUGHT)
	if shatters > previous.shatters:
		changes.append(Change.SHATTERED)
	return changes
