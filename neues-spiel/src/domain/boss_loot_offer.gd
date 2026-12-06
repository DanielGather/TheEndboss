class_name BossLootOffer
extends RefCounted
## Die Beute-Auswahl nach einem Boss-Sieg (`BossLootOffer` und `BossLootClaimStatus` in
## useBossLootOffer.ts in TheIdle, Regel 5): die angebotenen Items und wo die Auswahl steht.
## Zustände: `CHOOSING` (der Spieler wählt), `CLAIMING` (das gewählte Item wird abgeholt, die
## Auswahl ist gesperrt), `FAILED` (das Abholen ist gescheitert, z. B. BOSS_LOOT_NO_STORAGE_SPACE
## bei vollem Lager: die Auswahl bleibt offen, mit der Meldung der Domain) und `CLAIMED` (das Item
## liegt im Lager; nur dieser Zustand kennt das gewählte Item).
##
## Das Objekt entscheidet nur, wann gewählt werden darf; das Abholen selbst ist
## `GameState.claim_boss_loot` (`BossLootClaim`). Die Szene ruft `begin_claim`, dann die Aktion und
## gibt ihr `Outcome` an `finish_claim`. Wie `BossEncounter` gehört es dem Lauf, nie dem
## Spielstand.

enum Phase { CHOOSING, CLAIMING, FAILED, CLAIMED }

## Die angebotenen Item-IDs in der Reihenfolge der Ziehung. Nach `create` nie verändert.
var offered_item_ids: Array[String]
## In dieser Qualität kommt das gewählte Item (Boss-Stufe, PRD Balancing-Leiter 7.3). Nach `create`
## nie verändert.
var quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL

## Je angebotenem Item sein schon gewürfeltes Stück (PRD Item-Affixe 4.7: Werte, Sockel, Qualität
## und Kunstwerk-Effekt stehen beim Anbieten fest); leer ohne Ausrüstungs-Quelle des Bosses.
var _gear: Dictionary[String, GearDrop] = {}
var _phase: Phase = Phase.CHOOSING
var _claiming_item_id: String = ""
var _claimed_item_id: String = ""
var _failure: Outcome = null


## Ein Angebot mit diesen Items (mindestens eines, keines doppelt) in dieser Qualität.
static func create(
	item_ids: Array[String], loot_quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL
) -> BossLootOffer:
	assert(not item_ids.is_empty(), "Ein Angebot hat mindestens ein Item.")
	var distinct_item_ids: Dictionary[String, bool] = {}
	for item_id in item_ids:
		distinct_item_ids[item_id] = true
	assert(distinct_item_ids.size() == item_ids.size(), "Ein Item wird nie doppelt angeboten.")
	var offer := BossLootOffer.new()
	offer.offered_item_ids = item_ids.duplicate()
	offer.quality = loot_quality
	return offer


## Zieht das Angebot nach einem Sieg (`rollBossLootOffer`). `null`, wenn nichts fallen kann (keine
## Beute mit `drop_chance` über 0): Dann gibt es nichts zu wählen. `extra_items` und
## `loot_quality` kommen von der Boss-Stufe. Mit `content` und einer Ausrüstungs-Quelle an der
## Beute-Tabelle wird jedes angebotene Stück sofort gewürfelt, aus dem Fenster der `boss_tier`.
static func roll(
	loot_table: BossLootTable,
	rng: RandomNumberGenerator,
	extra_items: int = 0,
	loot_quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL,
	content: GameContent = null,
	boss_tier: int = 1
) -> BossLootOffer:
	var item_ids := BossLoot.roll_boss_loot_offer(loot_table, rng, extra_items)
	if item_ids.is_empty():
		return null
	var offer := create(item_ids, loot_quality)
	if content == null or content.gear_affixes == null or loot_table.gear_source == null:
		return offer
	for item_id in item_ids:
		var rolled := GearFind.roll_piece(
			item_id, loot_table.gear_source, boss_tier, loot_table.boss_id, content, rng
		)
		if rolled == null:
			continue
		# Mindestens die Qualität der Boss-Stufe; ein besserer Wurf bleibt.
		offer._gear[item_id] = GearDrop.create(
			item_id,
			maxi(rolled.quality, loot_quality) as ItemQuality.Tier,
			rolled.artwork_effect_id,
			rolled.affixes
		)
	return offer


## Das gewürfelte Stück zu diesem angebotenen Item, oder `null` (kein gewürfeltes Angebot).
func get_gear(item_id: String) -> GearDrop:
	return _gear.get(item_id, null)


## In dieser Qualität kommt dieses Item: die seines gewürfelten Stücks, sonst die des Angebots.
func get_quality_of(item_id: String) -> ItemQuality.Tier:
	var gear_drop := get_gear(item_id)
	return gear_drop.quality if gear_drop != null else quality


func get_phase() -> Phase:
	return _phase


## Darf gewählt werden? In `CHOOSING` und in `FAILED` (die Auswahl bleibt nach einem Fehlschlag
## offen); während des Abholens und danach nicht.
func is_choosable() -> bool:
	return _phase == Phase.CHOOSING or _phase == Phase.FAILED


## Der Spieler wählt dieses Item: Das Abholen beginnt und sperrt die Auswahl. Gibt zurück, ob die
## Wahl gilt; nicht gewählt werden kann außerhalb von `CHOOSING` und `FAILED` und ein Item, das
## nicht angeboten wurde.
func begin_claim(item_id: String) -> bool:
	if not is_choosable() or not offered_item_ids.has(item_id):
		return false
	_phase = Phase.CLAIMING
	_claiming_item_id = item_id
	_failure = null
	return true


## Das Ergebnis des Abholens (`GameState.claim_boss_loot`): Erfolg legt das Item ins Lager
## (`CLAIMED`), ein Fehlschlag lässt die Auswahl offen (`FAILED`, Code und Meldung bleiben für die
## Anzeige). Gibt zurück, ob das Ergebnis gilt: nur während des Abholens.
func finish_claim(claim_outcome: Outcome) -> bool:
	if _phase != Phase.CLAIMING:
		return false
	if claim_outcome.is_ok:
		_phase = Phase.CLAIMED
		_claimed_item_id = _claiming_item_id
	else:
		_phase = Phase.FAILED
		_failure = claim_outcome
	return true


## Das Item, das gerade abgeholt wird (leer, wenn nicht abgeholt wird).
func get_claiming_item_id() -> String:
	return _claiming_item_id if _phase == Phase.CLAIMING else ""


## Das abgeholte Item (leer, solange nichts abgeholt ist).
func get_claimed_item_id() -> String:
	return _claimed_item_id


## Warum das letzte Abholen gescheitert ist (`null`, außer in `FAILED`).
func get_failure() -> Outcome:
	return _failure
