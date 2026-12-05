class_name RuneWordCatalog
extends Resource
## Die Runenwörter (PRD Zauber, Auslöser, Runenwörter 6): welche Runenfolgen eine Zusatzregel geben
## und bis zu welcher Stufe. Hängt am Runen-Katalog (`RuneCatalog.words`).

## Höchste Stufe eines Worts aus seinen Runen (die niedrigste wirkende Stufe seiner Runen wird
## darauf gedeckelt). Beispiel: 3.
@export var max_word_level: int = 3
## Wie viele Stufen jedes Wort in der Config hat: eine mehr als `max_word_level`, weil der Knoten
## Wortgewalt des Runenmeisters die Stufe um eins hebt (PRD 6.1). Beispiel: 4.
@export var level_count: int = 4
## Die Wörter in der Reihenfolge des Regeln-Fensters.
@export var words: Array[RuneWordDef] = []
## Die Runentafel, die ein unbekanntes Wort verrät, und woher sie kommt (PRD 6.2).
@export var tablet: RuneTabletConfig
## Die Texte der Seite „Runenwörter“ im Regeln-Fenster und in der Enzyklopädie (Etappe 15).
@export var info: RuneWordInfoConfig


## Das Wort mit dieser Kennung, oder `null`.
func get_word(word_id: StringName) -> RuneWordDef:
	for word in words:
		if word != null and word.id == word_id:
			return word
	return null


## Prüft sich selbst (Regel 8) gegen die Runen in `runes`: Stufen, jedes Wort, keine doppelte
## Kennung oder Runenfolge. Leere Liste = gültig.
func validate(runes: RuneCatalog) -> Array[String]:
	var problems: Array[String] = []
	if max_word_level < 1 or level_count < max_word_level:
		problems.append("max_word_level muss mindestens 1, level_count mindestens so groß sein.")
	if words.is_empty():
		problems.append("words ist leer.")
	if tablet == null:
		problems.append("tablet fehlt.")
	else:
		for tablet_problem in tablet.validate():
			problems.append("tablet: %s" % tablet_problem)
	if info == null:
		problems.append("info fehlt.")
	else:
		for info_problem in info.validate():
			problems.append("info: %s" % info_problem)
	var seen_ids: Dictionary[StringName, bool] = {}
	var seen_sequences: Dictionary[String, bool] = {}
	for index in words.size():
		var word := words[index]
		if word == null:
			problems.append("words[%d] fehlt." % index)
			continue
		for word_problem in word.validate(level_count, runes):
			problems.append('words[%d] "%s": %s' % [index, word.id, word_problem])
		var sequence := ",".join(PackedStringArray(word.rune_ids))
		if seen_ids.has(word.id) or seen_sequences.has(sequence):
			problems.append('Kennung oder Runenfolge von "%s" ist doppelt.' % word.id)
		seen_ids[word.id] = true
		seen_sequences[sequence] = true
	return problems
