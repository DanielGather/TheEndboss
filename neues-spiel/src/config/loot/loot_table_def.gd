class_name LootTableDef
extends Resource
## Eine Beute-Tabelle (PRD_Beute_Fortschrittskette 4.1) für die neuen Quellen: Elite-Zusatz,
## Schatz-Goblin, Truhen, Boss-Material. Die Drops der Gegner bleiben in `EnemyDef.drops`. Gewürfelt
## wird mit `LootRoller`: erst `guaranteed`, dann `independent`, dann `weighted`.

@export_group("Gruppen")
## Fallen immer (die Chance wird nicht gewürfelt), mit ihrer Menge.
@export var guaranteed: Array[LootEntryDef] = []
## Jeder Eintrag würfelt seine eigene Chance; nur hier wirkt ein `pity_key`.
@export var independent: Array[LootEntryDef] = []
## Aus dieser Gruppe werden `pick_count` Einträge nach Gewicht gezogen, ohne Zurücklegen.
@export var weighted: Array[LootEntryDef] = []
## So viele Züge aus `weighted` (0 = keiner). Mehr Züge als Einträge = jeder Eintrag einmal.
@export var pick_count: int = 0
## Chance in Prozent, dass die Auswahl überhaupt zieht (ein Wurf, dann alle `pick_count` Züge oder
## keiner). 100 = immer, ohne eigenen Wurf. Beispiel: Elite-Essenz 10 % (PRD Item-Umschmieden 4.4).
@export_range(0.0, 100.0, 0.1) var weighted_chance_percent: float = 100.0


## Alle Einträge aller Gruppen ohne Lücken (für die Verweisprüfung im `GameContent`).
func get_all_entries() -> Array[LootEntryDef]:
	var entries: Array[LootEntryDef] = []
	for entry: LootEntryDef in guaranteed + independent + weighted:
		if entry != null:
			entries.append(entry)
	return entries


## Prüft sich selbst (Regel 8): jeden Eintrag mit Gruppe und Index (`independent[1]: …`), dazu
## `pick_count` und dass ein `pity_key` nur in `independent` steht.
func validate() -> Array[String]:
	var problems: Array[String] = []
	_append_entry_problems(problems, "guaranteed", guaranteed, false)
	_append_entry_problems(problems, "independent", independent, true)
	_append_entry_problems(problems, "weighted", weighted, false)
	if pick_count < 0:
		problems.append("pick_count muss mindestens 0 sein (ist %d)." % pick_count)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"weighted_chance_percent", weighted_chance_percent, 0.0, 100.0
		)
	)
	return problems


func _append_entry_problems(
	problems: Array[String], group: String, entries: Array[LootEntryDef], allows_pity: bool
) -> void:
	for index in entries.size():
		var prefix := "%s[%d]: " % [group, index]
		var entry := entries[index]
		if entry == null:
			problems.append(prefix + "fehlt.")
			continue
		for problem in entry.validate():
			problems.append(prefix + problem)
		if not allows_pity and not entry.pity_key.is_empty():
			problems.append(prefix + "pity_key wirkt nur bei unabhängigen Einträgen.")
