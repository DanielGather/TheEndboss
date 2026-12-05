class_name RuneWords
extends RefCounted
## Erkennt die Runenwörter in einem Stab (PRD Zauber, Auslöser, Runenwörter 6.1), reine Funktion
## (Regel 5). Ein Wort steht, wenn seine Runen in benachbarten Plätzen (lückenlos; hinter einer
## gefräßigen Rune zählt der Platz nach dem, den sie mitbelegt) in genau seiner Reihenfolge stecken
## und alle wirken: Eine Leitrune, eine Rune, die nicht zum Zauber passt, und eine Wechsel-Rune, die
## eine vordere überstimmt, zählen nicht und unterbrechen die Nachbarschaft wie ein leerer Platz.
## Verderbte Runen zählen als ihre Rune. Jede Rune gehört zu höchstens einem Wort; bei
## Überschneidung gilt das Wort, das weiter links beginnt (bei gleichem Anfang das vordere im
## Katalog). Dasselbe Wort zählt nur einmal.


## Die Wörter in `runes` (Reihenfolge der Plätze) nach `catalog` (`null` = keine), von links
## nach rechts, nur Wörter, die zu `ability_tags` passen (`RuneWordDef.required_tags`).
## `level_bonus` hebt ihre Stufe (Wortgewalt des Runenmeisters). `blocked` sind die Plätze, die
## eine gefräßige Rune mitbelegt (`VoraciousSlots.get_blocked_slots`): Ihr rechter Nachbar ist der
## Platz danach.
static func find(
	runes: Array[LoadoutRune],
	catalog: RuneWordCatalog,
	ability_tags: int,
	level_bonus: int = 0,
	blocked: Dictionary[int, int] = {}
) -> Array[LoadoutRuneWord]:
	var found: Array[LoadoutRuneWord] = []
	if catalog == null:
		return found
	var by_slot: Dictionary[int, LoadoutRune] = {}
	for loadout_rune in runes:
		if loadout_rune.is_active:
			by_slot[loadout_rune.slot_index] = loadout_rune
	var used: Dictionary[int, bool] = {}
	var used_words: Dictionary[StringName, bool] = {}
	var slots := by_slot.keys()
	slots.sort()
	for start: int in slots:
		if used.has(start):
			continue
		for word in catalog.words:
			if word == null or used_words.has(word.id) or not word.fits_tags(ability_tags):
				continue
			var matched := _match_at(word, start, by_slot, used, blocked)
			if matched.is_empty():
				continue
			var level := mini(_lowest_level(matched, by_slot), catalog.max_word_level)
			level = clampi(level + level_bonus, 1, catalog.level_count)
			found.append(LoadoutRuneWord.create(word, matched, level))
			used_words[word.id] = true
			for slot_index in matched:
				used[slot_index] = true
			break
	return found


## Die Plätze des Worts ab `start`, wenn es dort steht; sonst leer.
static func _match_at(
	word: RuneWordDef,
	start: int,
	by_slot: Dictionary[int, LoadoutRune],
	used: Dictionary[int, bool],
	blocked: Dictionary[int, int]
) -> Array[int]:
	var matched: Array[int] = []
	var slot_index := start
	for offset in word.rune_ids.size():
		if offset > 0:
			slot_index += 1
			while blocked.has(slot_index):
				slot_index += 1
		if used.has(slot_index) or not by_slot.has(slot_index):
			return [] as Array[int]
		if by_slot[slot_index].rune.id != word.rune_ids[offset]:
			return [] as Array[int]
		matched.append(slot_index)
	return matched


static func _lowest_level(slots: Array[int], by_slot: Dictionary[int, LoadoutRune]) -> int:
	var lowest := 0
	for slot_index in slots:
		var level := by_slot[slot_index].level
		lowest = level if lowest == 0 else mini(lowest, level)
	return lowest
