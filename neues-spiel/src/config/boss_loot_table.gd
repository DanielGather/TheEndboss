class_name BossLootTable
extends Resource
## Die Beute eines Bosses (BossLootTable in bossLoot.types.ts, dort eine Datei je Boss in
## boss-loot/<boss>.loot.ts). Nach dem Sieg werden `offered_item_count` verschiedene Items aus
## `drops` gezogen - je höher die `drop_chance`, desto wahrscheinlicher wird das Teil angeboten -
## und der Spieler wählt eines davon (`BossLoot.roll_boss_loot_offer`, `BossLootClaim`).
##
## Ein neuer Boss = eine neue Tabelle (`src/config/boss_loot/<boss>_loot.tres`), eingetragen in
## `GameContent.boss_loot_tables`, dazu seine Items in `src/config/items/` und je Item ein
## Eintrag in der `ItemUpgradeConfig`.

@export_group("Boss")
## Dieselbe ID, unter der der Kampf sein Ergebnis meldet (z. B. "warlock"). Pflicht, eindeutig über
## alle Tabellen.
@export var boss_id: String = ""

@export_group("Auswahl")
## Wie viele verschiedene Items nach dem Sieg zur Auswahl stehen. Mindestens 1 und höchstens so
## viele, wie es Teile mit `drop_chance` über 0 gibt.
@export var offered_item_count: int = 0

@export_group("Beute")
## Alle möglichen Beuteteile. Pro Item höchstens ein Eintrag.
@export var drops: Array[BossLootDrop] = []

@export_group("Tiers")
## Mit welchen Tiers die Teile dieses Bosses je Boss-Stufe fallen und welche Stückzahl-Affixe sie
## tragen können (PRD Item-Affixe 4.5). `null` = die Teile würfeln keine Affixe.
@export var gear_source: GearSourceDef


## Ob dieses Item zur Beute des Bosses gehört, auch mit `drop_chance` 0 (ob es angeboten wurde,
## prüft niemand, siehe `BossLootClaim`).
func has_drop(item_id: String) -> bool:
	for drop in drops:
		if drop != null and drop.item_id == item_id:
			return true
	return false


## Die Teile, die fallen können (`drop_chance` über 0), in der Reihenfolge der Tabelle.
func get_droppable_drops() -> Array[BossLootDrop]:
	var droppable_drops: Array[BossLootDrop] = []
	for drop in drops:
		if drop != null and drop.drop_chance > 0.0:
			droppable_drops.append(drop)
	return droppable_drops


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren und Ausrüstung sind
## und ob die `boss_id` über alle Tabellen eindeutig ist, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if boss_id.is_empty():
		problems.append("boss_id fehlt.")
	if offered_item_count < 1:
		problems.append("offered_item_count muss mindestens 1 sein (ist %d)." % offered_item_count)

	var seen_item_ids: Dictionary[String, bool] = {}
	for drop_index in drops.size():
		var drop := drops[drop_index]
		if drop == null:
			problems.append("drops[%d] fehlt." % drop_index)
			continue
		for drop_problem in drop.validate():
			problems.append("drops[%d]: %s" % [drop_index, drop_problem])
		if seen_item_ids.has(drop.item_id):
			problems.append('doppeltes Beuteteil "%s".' % drop.item_id)
		seen_item_ids[drop.item_id] = true

	if gear_source != null:
		for source_problem in gear_source.validate():
			problems.append("gear_source: %s" % source_problem)

	var droppable_count := get_droppable_drops().size()
	if offered_item_count >= 1 and droppable_count < offered_item_count:
		problems.append(
			(
				"bietet %d Items an, aber nur %d haben eine drop_chance über 0."
				% [offered_item_count, droppable_count]
			)
		)
	return problems
