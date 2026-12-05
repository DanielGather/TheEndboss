class_name LoadoutRuneWord
extends RefCounted
## Ein Runenwort im Aufbau eines Stabs (`StaffLoadout.rune_words`, PRD Zauber, Auslöser,
## Runenwörter 6.1): welches Wort, in welchen Plätzen und auf welcher Stufe. Nach `create` nie
## verändert.

## Das Wort.
var word: RuneWordDef
## Die Plätze seiner Runen von links nach rechts (ab 0, benachbart).
var slot_indices: Array[int] = []
## Die Stufe des Worts: die niedrigste wirkende Stufe seiner Runen, gedeckelt, plus Wortgewalt.
var level: int = 1


static func create(rune_word: RuneWordDef, slots: Array[int], word_level: int) -> LoadoutRuneWord:
	var loadout_word := LoadoutRuneWord.new()
	loadout_word.word = rune_word
	loadout_word.slot_indices = slots
	loadout_word.level = word_level
	return loadout_word


## Die Zusatzregel auf seiner Stufe.
func get_effect() -> RuneWordEffect:
	return word.get_effect(level)
